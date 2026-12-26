local _,ns=...
local L,H=ns.LycheeUILoad,ns.LycheeWidgetTools
if not L then return end
local F=L.WidgetFactories
local max=math.max
local compact={variant="compact",backed=true,textColor="text"}
local function Message(self,err)
 if self.error==err then return end
 self.error=err
 self._ui:SetText(self.help,err or self.hint)
 self._ui:Color(self.help,err and self._ui._tokens.danger or self._ui._tokens.muted)
end
local function CheckText(self,text)
 local err=self.validate and self.validate(text,self) or nil
 Message(self,err)
 return not err,text
end
local function Validate(self) return CheckText(self,self.box:GetText() or "") end
local function Commit(self)
 local ok,text=Validate(self)
 if not ok then return false end
 local changed=text~=self.value
 self.value=text;self.dirty=false
 self.box:ClearFocus()
 if changed and self.change then self.change(text,self) end
 return true
end
local function Reset(self,value)
 if self.field.released then return end
 self.field:SetValue(value)
 self.value=self.box._lycheeText
 self.dirty=false;Message(self,nil)
end
local function Revert(self) Reset(self,self.value) end
local function Edited(field,text,user,notify)
 if not notify then return end
 local self=field:GetParent()
 self.dirty=text~=self.value
 if self.live then CheckText(self,text) else Message(self,nil) end
end
local function Enter(box) Commit(box:GetParent():GetParent()) end
local function Escape(box) Revert(box:GetParent():GetParent()) end
local function ReleaseInput(self)
 if self.released then return end
 self.released=true;self.validate,self.change,self.live=nil,nil,nil
 self._ui.fontLayouts[self]=nil
 self:SetValue("");self.field:Release();self:Hide()
end
local function InputWidth(self,w)
 self.field:SetWidth(w);self.help:SetWidth(w)
 if self.field.placeholder then self.field.placeholder:SetWidth(max(1,w-self._ui._tokens.editInset*2)) end
end
local function InputLayout(self)
 self:SetHeight(self.field:GetHeight()+self._ui._tokens.stepGap+self._ui:GetLineHeight("caption"))
end
function F.ValidatedInput(ui,parent,options)
 local o=options or H.empty
 local f=H.Frame(ui,parent,o.width or "viewportWidth","fieldHeight")
 f._ui,f.hint,f.validate,f.live,f.change=ui,o.hint or "",o.validate,o.live,o.onCommit
 f.field=ui.C.Edit(f,f:GetWidth(),ui._tokens.fieldHeight)
 f.field:SetPoint("TOPLEFT");f.box=f.field.box
 ui.C._ObserveEdit(f.field,Edited)
 if o.placeholder then f.field:SetPlaceholder(o.placeholder) end
 f.help=ui.C.Text(f,f.hint,"caption","muted",f:GetWidth())
 f.help:SetPoint("TOPLEFT",f.field,"BOTTOMLEFT",0,-ui._tokens.stepGap);f.help:SetWordWrap(false)
 f.Validate,f.Commit,f.SetValue,f.Revert=Validate,Commit,Reset,Revert
 f.Release=ReleaseInput
 f.box:HookScript("OnEnterPressed",Enter)
 f.box:HookScript("OnEscapePressed",Escape)
 f:SetValue(o.value);InputLayout(f);f.LayoutFonts=InputLayout;ui.fontLayouts[f]=true
 f:SetScript("OnSizeChanged",InputWidth)
 return f
end

local function RowLayout(self,w)
 local available=max(1,w-self.gap-self.control:GetWidth())
 self.label:SetWidth(available)
 if self.detail then self.detail:SetWidth(available) end
end
local function ControlResize(control)
 local self=control:GetParent()
 RowLayout(self,self:GetWidth())
end
function F.FormRow(ui,parent,title,control,options)
 local o=options or H.empty
 local f=H.Frame(ui,parent,o.width or "viewportWidth",o.height or "listRowHeight")
 f.gap=H.Gap(ui,o.gap or "controlGap")
 f.control=control(f,ui)
 if not f.control or f.control:GetParent()~=f then error("form control must be a direct child",2) end
 f.control:SetPoint("RIGHT");f.control:HookScript("OnSizeChanged",ControlResize)
 f.label=ui.C.Text(f,title,"label","text");f.label:SetWordWrap(false)
 if o.detail then
  f.label:SetPoint("BOTTOMLEFT",f,"LEFT",0,ui._tokens.stepGap*.5)
  f.detail=ui.C.Text(f,o.detail,"caption","muted");f.detail:SetWordWrap(false)
  f.detail:SetPoint("TOPLEFT",f,"LEFT",0,-ui._tokens.stepGap*.5)
 else f.label:SetPoint("LEFT") end
 f:SetScript("OnSizeChanged",RowLayout);RowLayout(f,f:GetWidth())
 return f
end

local function Delta(self,value,baseline)
 if not H.Finite(value) or not H.Finite(baseline) then error("expected finite comparison values",2) end
 if self.value==value and self.baseline==baseline then return false end
 local d=value-baseline
 self.value,self.baseline=value,baseline
 local sign=d==0 and 0 or (d>0)~=self.inverse and 1 or -1
 self._ui:SetText(self.label,self.format and self.format(d,value,baseline) or (d>0 and "+" or "")..d)
 self._ui:Color(self.label,sign==0 and self.flat or sign>0 and self.up or self.down)
 return true
end
function F.Delta(ui,parent,options)
 local o=options or H.empty
 local f=H.Frame(ui,parent,o.width or "buttonWidth",o.height or "badgeHeight")
 f._ui,f.format,f.inverse=ui,o.format,o.inverse==true
 f.up,f.down,f.flat=H.Color(ui,o.up or "good"),H.Color(ui,o.down or "danger"),H.Color(ui,o.flat or "muted")
 f.label=ui.C.Text(f,"",o.font or "label");f.label:SetAllPoints(f);f.label:SetJustifyH(o.align or "RIGHT")
 f.SetValue=Delta;f:SetValue(o.value or 0,o.baseline or 0)
 return f
end

local function Respond(self,accepted)
 if not self:IsShown() then return end
 local handler=self.handler
 self.handler=nil;self:Hide()
 if handler then handler(accepted,self) end
end
local function Close(f) Respond(f,false) end
local function Choose(b) Respond(b:GetParent(),b.accepted==true) end
local function Unbind(f) f.handler=nil end
local function Open(self,title,detail,handler)
 self.generation=self.generation+1
 self.accept.targetKey,self.cancel.targetKey,self.close.targetKey=self.generation,self.generation,self.generation
 self._ui:SetText(self.title,title);self._ui:SetText(self.detail,detail)
 if self.fitContent then
  local t=self._ui._tokens
  self:SetHeight(max(t.confirmHeight,t.modalContentTop+math.ceil(self.detail:GetStringHeight())+t.modalPadding*2+self.accept:GetHeight()))
 end
 self.handler=handler;self:Show()
end
function F.ConfirmDialog(ui,parent,options)
 local o=options or H.empty
 local f=ui.C.Modal(parent,o.width,o.height or "confirmHeight","",Close)
 f.fitContent=o.height==nil
 f._ui,f.generation,f.Open=ui,0,Open
 local pad=ui._tokens.modalPadding
 f.detail=ui.C.Text(f,"","body","text",max(1,f:GetWidth()-pad*2));f.detail:SetWordWrap(true)
 f.detail:SetPoint("TOPLEFT",f.content,"TOPLEFT")
 local accept,cancel=ui.Client:ConfirmLabels()
 f.accept=ui.C.Button(f,o.accept or accept,o.buttonWidth,Choose,{variant="primary"})
 f.accept.accepted=true;f.accept:SetPoint("BOTTOMRIGHT",-pad,pad)
 f.cancel=ui.C.Button(f,o.cancel or cancel,o.buttonWidth,Choose,{variant="tonal"})
 f.cancel:SetPoint("RIGHT",f.accept,"LEFT",-ui._tokens.sectionGap,0)
 f:HookScript("OnHide",Unbind)
 return f
end

local states={empty="empty-state",loading="waiting",error="status-error",success="status-success",info="status-info",warning="status-warn"}
local function Retry(b)
 local self=b:GetParent()
 if self.handler then self.handler(self) end
end
local function ClearView(self)
 self.handler=nil
 if self.action then self.action:Hide() end
 self:Hide()
end
local function View(self,state,title,detail,action,handler)
 local symbol=states[state]
 if not symbol then error("invalid feedback state",2) end
 local ui=self._ui
 if self.state~=state then self.icon:SetSprite(symbol);self.state=state end
 ui:SetText(self.title,title);ui:SetText(self.detail,detail)
 self.handler=handler
 if action and handler then
  if not self.action then
   self.action=ui.C.Button(self,action,self.buttonWidth,Retry,compact)
   self.action:SetPoint("BOTTOM")
  end
  self.action.targetKey=(self.action.targetKey or 0)+1
  ui:SetText(self.action.label,action);self.action:Show()
 elseif self.action then self.action:Hide() end
 if not self:IsShown() then self:Show() end
end
local function ViewWidth(self,w)
 self.title:SetWidth(w);self.detail:SetWidth(w)
end
function F.StateView(ui,parent,options)
 local o=options or H.empty
 local f=H.Frame(ui,parent,o.width or "viewportWidth",o.height or "emptyHeight")
 f._ui,f.buttonWidth=ui,o.buttonWidth
 f.icon=ui.C.Sprite(f,"empty-state",o.size or "compactHeight");f.icon:SetPoint("TOP")
 f.title=ui.C.Text(f,"","body","text");f.title:SetPoint("TOP",f.icon,"BOTTOM",0,-ui._tokens.stepGap)
 f.detail=ui.C.Text(f,"","caption","muted");f.detail:SetPoint("TOP",f.title,"BOTTOM",0,-ui._tokens.stepGap)
 f.title:SetJustifyH("CENTER");f.detail:SetJustifyH("CENTER")
 f.title:SetWordWrap(false);f.detail:SetWordWrap(false)
 f.SetState,f.Clear,f.Release=View,ClearView,ClearView
 ViewWidth(f,f:GetWidth());f:SetScript("OnSizeChanged",ViewWidth);f:Hide()
 return f
end

local function SkeletonLayout(self,w,h)
 local size=max(1,(h-self.gap*(#self.stripes-1))/#self.stripes)
 for i,t in ipairs(self.stripes) do
  local width=max(1,w*self.widths[i])
  t:SetSize(width,size);H.SurfaceShape(t,width,size)
  t:SetPoint("TOPLEFT",0,-(i-1)*(size+self.gap))
 end
end
local defaultWidths={.64,1,.87}
function F.Skeleton(ui,parent,options)
 local o=options or H.empty
 local widths=o.widths or defaultWidths
 local f=H.Frame(ui,parent,o.width or "viewportWidth",o.height or "sectionHeight")
 f.stripes,f.widths,f.gap={},{},H.Gap(ui,o.gap or "sectionGap")
 local c=H.Color(ui,o.color or "control")
 for i=1,H.Slots(#widths) do f.widths[i]=H.Ratio(widths[i]);f.stripes[i]=H.SurfaceTexture(ui,f,"ARTWORK",c) end
 if ui._materials or o.materials then ui:BindMaterials(f,"Skeleton",{fill=f.stripes},o.materials) end
 SkeletonLayout(f,f:GetWidth(),f:GetHeight());f:SetScript("OnSizeChanged",SkeletonLayout)
 return f
end
