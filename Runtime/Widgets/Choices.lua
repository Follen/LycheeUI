-- User actions notify. Programmatic synchronization is silent.
local _,ns=...
local L,H=ns.LycheeUILoad,ns.LycheeWidgetTools
if not L then return end
local VertexColor=L._VertexColor
local F=L.WidgetFactories
local max,min,floor=math.max,math.min,math.floor
local compact={variant="compact",selectionMark=false}
local chip={variant="compact",selectionMark=false,backed=true,radius="listRadius"}
local function Selection(button,selected)
 button:SetActive(selected)
 if button.check then button.check:SetShown(selected) end
end
local function SetChoice(self,key,selected)
 local b=self.byKey[key]
 if not b then return false end
 if self.multiple then
  selected=selected==true
  if (b.active==true)==selected then return false end
 else
  if self.value==key then return false end
  local previous=self.byKey[self.value]
  if previous then Selection(previous,false) end
  self.value=key;selected=true
 end
 Selection(b,selected)
 return true
end
local function IsSelected(self,key)
 local b=self.byKey[key]
 return b~=nil and b.active==true
end
local function Choose(b)
 local self=b:GetParent()
 if SetChoice(self,b.targetKey,not b.active) and self.change then self.change(b.targetKey,b.active,self) end
end
local function Wrap(self,w)
 if w==self._width or w<=0 then return end
 self._width=w
 local gap,height=self.gap,self.itemHeight
 local cols=min(self.columns,max(1,floor((w+gap)/(self.minWidth+gap))))
 local width=(w-(cols-1)*gap)/cols
 if self.swatches then width=min(width,height) end
 for i=1,#self.buttons do
  local b=self.buttons[i]
  b:SetPoint("TOPLEFT",(i-1)%cols*(width+gap),-floor((i-1)/cols)*(height+gap))
  b:SetWidth(width)
  if not self.swatches then b.label:SetWidth(max(1,width-self.inset)) end
 end
 local total=math.ceil(#self.buttons/cols)*(height+gap)-gap
 if self:GetHeight()~=total then self:SetHeight(total) end
end
local function ReleaseGroup(self)
 self.change=nil;self:Hide()
end
local function RefreshSwatch(b)
 local phase=b:GetInteractionState()
 local t=b._ui._tokens
 local ring=phase=="pressed" and t.brand or phase=="hover" and t.text or b.active and t.primary or t.outline
 if b.ringColor~=ring then VertexColor(b.ring,ring);b.ringColor=ring end
end
local function ActiveSwatch(b,value)
 b.active=value;RefreshSwatch(b)
end
local function Swatch(ui,f,size,color)
 local b=CreateFrame("Button",nil,f);b:SetSize(size,size)
 b._ui,b.RefreshStyle,b.SetActive=ui,RefreshSwatch,ActiveSwatch
 ui._BindButton(b,Choose)
 local path=ui._tokens.media.."circle.tga"
 b.ring=b:CreateTexture(nil,"BACKGROUND");b.ring:SetTexture(path);b.ring:SetAllPoints(b)
 local inset=min(size*.25,ui._tokens.slotBorder)
 b.swatch=b:CreateTexture(nil,"ARTWORK");b.swatch:SetTexture(path)
 b.swatch:SetPoint("TOPLEFT",inset,-inset);b.swatch:SetPoint("BOTTOMRIGHT",-inset,inset)
 VertexColor(b.swatch,color);RefreshSwatch(b)
 return b
end
local function Choices(ui,parent,items,o,swatches)
 local count=H.Slots(#items)
 local height=H.Measure(ui,o.height or (swatches and "swatchSize" or "chipHeight"))
 local f=H.Frame(ui,parent,o.width or "viewportWidth",height)
 f.buttons,f.byKey,f.change,f.multiple={},{},o.onChange,o.multiple
 f.gap=H.Gap(ui,o.gap or "controlGap")
 f.columns=H.Slots(o.columns or count)
 f.swatches,f.inset,f.itemHeight=swatches,ui._tokens.controlInset*2,height
 f.minWidth=H.Measure(ui,o.minWidth or (swatches and height or "chipMinWidth"))
 for i=1,count do
  local d=items[i]
  local key=d.value
  if key==nil or key==false or f.byKey[key] then error("choices require unique non-false values",3) end
  local b
  if swatches then
   local color=H.Color(ui,d.color)
   b=Swatch(ui,f,height,color)
   local ink=color[1]*.30+color[2]*.59+color[3]*.11>.55 and "surface" or "onPrimary"
   b.check=ui.C.Sprite(b,"mono-check-on",height*.65,nil,ink)
   b.check:SetDrawLayer("OVERLAY");b.check:SetPoint("CENTER");b.check:Hide()
  else
   b=ui.C.Button(f,d.label or "",height,Choose,o.button or chip)
   b:SetHeight(height);b.label:SetWordWrap(false);b.label:SetJustifyH("CENTER")
  end
  b:SetAvailable(not d.disabled);b.targetKey=key
  f.buttons[i],f.byKey[key]=b,b
  if o.multiple and d.selected or not o.multiple and o.value==key then SetChoice(f,key,true) end
 end
 f.SetValue,f.IsSelected,f.Release=SetChoice,IsSelected,ReleaseGroup
 Wrap(f,f:GetWidth());f:SetScript("OnSizeChanged",Wrap)
 return f
end
function F.ChipGroup(ui,parent,items,options) return Choices(ui,parent,items,options or H.empty,false) end
function F.SwatchGroup(ui,parent,items,options) return Choices(ui,parent,items,options or H.empty,true) end

local function Tab(self,key)
 local b=self.byKey[key]
 if not b or not b:IsEnabled() or self.value==key or self.released then return false end
 local page=self.pages[key]
 if not page then
  page=CreateFrame("Frame",nil,self.body);page:SetAllPoints(self.body)
  page:Hide();self.pages[key]=page
  b.build(page,key,self)
 end
 if self.value then
  self.pages[self.value]:Hide()
  self.byKey[self.value]:SetActive(false)
 end
 self.value=key
 b:SetActive(true);page:Show()
 return true
end
local function TabClick(b)
 local self=b:GetParent()
 if Tab(self,b.targetKey) and self.change then self.change(self.value,self) end
end
local function LayoutTabs(self,w)
 if w<=0 then return end
 local width=max(1,(w-self.gap*(#self.buttons-1))/#self.buttons)
 for i,b in ipairs(self.buttons) do
  b:SetWidth(width);b:SetPoint("TOPLEFT",(i-1)*(width+self.gap),0)
  b.label:SetWidth(max(1,width-self.inset))
 end
end
local function ReleaseTabs(self)
 if self.released then return end
 self.released=true;self.change=nil
 self:Hide()
 for _,b in ipairs(self.buttons) do
  local page=self.pages[b.targetKey]
  if page and page.Release then page:Release() end
  b.build=nil
 end
end
function F.Tabs(ui,parent,items,options)
 local o=options or H.empty
 local n=H.Slots(#items)
 local f=H.Frame(ui,parent,o.width or "viewportWidth",o.height or "viewportHeight")
 f.body=CreateFrame("Frame",nil,f)
 f.buttons,f.byKey,f.pages,f.change={},{},{},o.onChange
 f.gap=H.Gap(ui,o.gap or "segmentGap");f.inset=ui._tokens.segmentTextInset*2
 local first
 for i=1,n do
  local d=items[i];local key=d.value
  if not key or f.byKey[key] or type(d.build)~="function" then error("invalid or duplicate tab",2) end
  local b=ui.C.Button(f,d.label,1,TabClick,o.button or compact)
  b.targetKey,b.build=key,d.build
  b.label:SetWordWrap(false);b.label:SetJustifyH("CENTER");b:SetAvailable(not d.disabled)
  f.buttons[i],f.byKey[key]=b,b
  if not d.disabled and not first then first=key end
 end
 f.body:SetPoint("TOPLEFT",0,-f.buttons[1]:GetHeight()-f.gap)
 f.body:SetPoint("BOTTOMRIGHT")
 f.SetValue,f.Release=Tab,ReleaseTabs
 LayoutTabs(f,f:GetWidth());f:SetScript("OnSizeChanged",LayoutTabs)
 if not Tab(f,o.value or first) and first then Tab(f,first) end
 return f
end

local function Expand(self,enabled)
 enabled=enabled==true
 if self.expanded==enabled then return false end
 if enabled and self.build then self.build(self.body,self);self.build=nil end
 self.expanded=enabled
 self.toggle:SetActive(enabled);self.body:SetShown(enabled)
 if self.arrow then self.arrow:SetSprite(enabled and "go-down" or "go-right") end
 self:SetHeight(self.toggle:GetHeight()+(enabled and self.body:GetHeight()+self.gap or 0))
 return true
end
local function DisclosureClick(button)
 local self=button:GetParent()
 if Expand(self,not self.expanded) and self.change then self.change(self.expanded,self) end
end
local function ReleaseDisclosure(self)
 if self.released then return end
 self.released=true;self.build=nil
 if self.body.Release then self.body:Release() end
 ReleaseGroup(self)
end
local function BodyHeight(body,_,height)
 local self=body:GetParent()
 if self.expanded then self:SetHeight(self.toggle:GetHeight()+height+self.gap) end
end
function F.Disclosure(ui,parent,title,options)
 local o=options or H.empty
 local f=H.Frame(ui,parent,o.width or "viewportWidth",o.height or "sectionHeight")
 f.toggle=ui.C.Button(f,title,f:GetWidth(),DisclosureClick,o.button or compact)
 f.toggle:SetHeight(f:GetHeight());f.toggle:SetPoint("TOPLEFT");f.toggle:SetPoint("TOPRIGHT")
 if o.arrow~=false then
  f.arrow=ui.C.Sprite(f.toggle,"go-right","iconButtonSize")
  f.arrow:SetPoint("RIGHT",-ui._tokens.controlInset,0)
  f.toggle.label:ClearAllPoints();f.toggle.label:SetJustifyH("LEFT")
  f.toggle.label:SetPoint("LEFT",ui._tokens.controlInset,0);f.toggle.label:SetPoint("RIGHT",f.arrow,"LEFT",-ui._tokens.controlGap,0)
 end
 f.body=H.Frame(ui,f,f:GetWidth(),o.bodyHeight or "feedbackHeight")
 f.gap=H.Gap(ui,o.gap or "controlGap")
 f.body:SetPoint("TOPLEFT",f.toggle,"BOTTOMLEFT",0,-f.gap)
 f.body:SetPoint("TOPRIGHT",f.toggle,"BOTTOMRIGHT",0,-f.gap)
 f.body:SetScript("OnSizeChanged",BodyHeight)
 f.build,f.change,f.SetExpanded=o.build,o.onChange,Expand
 f.Release=ReleaseDisclosure
 f:SetExpanded(o.expanded)
 return f
end

local function Page(self,value,pages)
 pages=pages or self.pages
 if not H.Finite(pages) or pages<0 or pages%1~=0 or not H.Finite(value) then error("invalid pagination",2) end
 local current=min(pages,max(1,floor(value)))
 if self.value==current and self.pages==pages then return false end
 self.value,self.pages=current,pages
 self.prev:SetAvailable(current>1);self.next:SetAvailable(current<pages)
 self._ui:SetText(self.label,current.." / "..pages)
 return true
end
local function Flip(b)
 local self=b:GetParent()
 if Page(self,self.value+b.delta) and self.change then self.change(self.value,self) end
end
function F.Pagination(ui,parent,options)
 local o=options or H.empty
 local f=H.Frame(ui,parent,o.width or "stepperWidth",o.height or "compactHeight")
 f._ui,f.change,f.SetValue,f.Release=ui,o.onChange,Page,ReleaseGroup
 f.prev=ui.C.IconButton(f,"go-left",f:GetHeight(),Flip);f.prev.delta=-1;f.prev:SetPoint("LEFT")
 f.next=ui.C.IconButton(f,"go-right",f:GetHeight(),Flip);f.next.delta=1;f.next:SetPoint("RIGHT")
 f.label=ui.C.Text(f,"","label","text");f.label:SetPoint("CENTER")
 f:SetValue(o.value or 1,o.pages or 1)
 return f
end
