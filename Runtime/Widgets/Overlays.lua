local _,ns=...
local L,H=ns.LycheeUILoad,ns.LycheeWidgetTools
if not L then return end
local F=L.WidgetFactories
local min,max=math.min,math.max

-- Draw outside scroll clips, but measure and position in the anchor's units.
local function Position(f)
 if f.released then return end
 local a,ui=f.anchor,f._ui
 local root=ui.parent
 local scale=a:GetEffectiveScale()/root:GetEffectiveScale()
 if f:GetScale()~=scale then f:SetScale(scale) end
 local left=(root:GetLeft() or 0)/scale
 local bottom=(root:GetBottom() or 0)/scale
 local below=(a:GetBottom() or 0)-bottom
 local above=root:GetHeight()/scale-((a:GetTop() or 0)-bottom)
 local space=root:GetWidth()/scale
 local w,h=f:GetWidth(),f:GetHeight()
 local x=(a:GetLeft() or 0)-left
 local right=f.align=="right" or (f.align=="auto" and x+w>space)
 if right then x=x+a:GetWidth()-w end
 local up=f.side=="above"
 if up and above<h+f.gap and below>above then up=false
 elseif not up and below<h+f.gap and above>below then up=true end
 local dx=max(0,min(space-w,x))-((a:GetLeft() or 0)-left)
 f:ClearAllPoints()
 f:SetPoint(up and "BOTTOMLEFT" or "TOPLEFT",a,up and "TOPLEFT" or "BOTTOMLEFT",dx,up and f.gap or -f.gap)
end
local function Hidden(f)
 local ui=f._ui
 if ui._popover~=f then return end
 ui._popover=nil
 f.anchor._lycheePopovers[f]=nil
 if f:IsShown() then f:Hide() end
 f.catcher:Hide()
 if f.onClose then f.onClose(f) end
end
local function Close(f)
 if f._ui._popover~=f then return false end
 Hidden(f)
 return true
end
local function Open(f)
 local ui,a=f._ui,f.anchor
 if f.released or ui:IsHiding() or not a:IsVisible() or (a.IsEnabled and not a:IsEnabled()) then return false end
 if ui._popover==f then Position(f);return false end
 ui:CloseMenu()
 if ui._keyRecorder then ui._keyRecorder:Cancel() end
 if ui._popover then ui._popover:Close() end
 if ui._popover or f.released or ui:IsHiding() or not a:IsVisible() or (a.IsEnabled and not a:IsEnabled()) then return false end
 Position(f)
 ui._popover=f
 a._lycheePopovers[f]=true
 if f.outside then f.catcher:Show() end
 f:Show()
 return true
end
local function Toggle(f)
 if f:IsShown() then return f:Close() end
 return f:Open()
end
local function ReleasePopover(f)
 if f.released then return end
 f.released=true
 f:Close()
 f.catcher:SetScript("OnClick",nil)
 f.catcher._popover=nil
 f.onClose,f.anchor=nil,nil
 f:ClearAllPoints();f._ui:UnbindColor(f.fill)
end
local function DismissAnchor(anchor)
 for pop in pairs(anchor._lycheePopovers) do pop:Close() end
end
local function DismissOutside(catcher)
 catcher._popover:Close()
end
function F.Popover(ui,anchor,options)
 local o=options or H.empty
 local f=H.Frame(ui,ui.parent,o.width or "tooltipWidth",o.height or "feedbackHeight")
 f:Hide();f:SetFrameStrata("DIALOG");f:SetFrameLevel(80);f:SetClampedToScreen(true);f:EnableMouse(true)
 f._ui,f.anchor,f.onClose=ui,anchor,o.onClose
 f.side,f.align,f.gap=o.side or "below",o.align or "auto",H.Gap(ui,o.gap or "menuPopupGap")
 f.outside=o.dismissOutside~=false
 local shade=ui.C.Shadow(f,"menuRadius");f.fill=ui.C.Panel(f,"raised","menuRadius")
 if ui._materials or o.materials then ui:BindMaterials(f,"Popover",{surface=f.fill,shadow=shade},o.materials) end
 local pad=H.Gap(ui,o.padding or "menuPadding")
 f.content=CreateFrame("Frame",nil,f)
 f.content:SetPoint("TOPLEFT",pad,-pad);f.content:SetPoint("BOTTOMRIGHT",-pad,pad)
 local catcher=CreateFrame("Button",nil,ui.parent)
 catcher:Hide();catcher:SetAllPoints(ui.parent);catcher:SetFrameStrata("DIALOG");catcher:SetFrameLevel(79)
 catcher._popover=f
 catcher:RegisterForClicks("AnyDown");catcher:SetScript("OnClick",DismissOutside)
 f.catcher=catcher
 f.Open,f.Close,f.Toggle,f.Reposition,f.Release=Open,Close,Toggle,Position,ReleasePopover
 f:SetScript("OnHide",Hidden)
 if not anchor._lycheePopovers then
  anchor._lycheePopovers={}
  anchor:HookScript("OnHide",DismissAnchor)
  if anchor.IsEnabled then anchor:HookScript("OnDisable",DismissAnchor) end
 end
 return f
end

local function Disarm(clock)
 local alarm=clock.alarm
 if alarm then
  clock.alarm,clock.due=nil,nil
  alarm:Cancel()
 end
end
local function Schedule(ui,clock,now)
 if clock.firing then return end
 if clock.native then
  local due
  for _,at in pairs(clock.timed) do if not due or at<due then due=at end end
  if due==clock.due then return end
  Disarm(clock)
  if not due then return end
  local ok,alarm=pcall(clock.native,max(.001,due-now),clock.notify)
  if ok and alarm and alarm.Cancel then clock.alarm,clock.due=alarm,due;return end
  clock.native=nil
  for q,at in pairs(clock.timed) do
   q.items[1].remaining=max(.001,at-now)
   q.items[1].deadline=nil
  end
 end
 if not ui:IsHiding() and next(clock.timed) then
  if not ui.Motion:IsRunning(clock) then ui.Motion:Start(clock,clock.tick) end
 else ui.Motion:Stop(clock) end
end
local function Track(q)
 local ui,item=q._ui,q.items[1]
 local clock=ui._noticeClock
 local visible=item and not ui:IsHiding() and q.notice:IsVisible()
 if clock.native then
  local now=ui.Client:Now()
  if visible and item.remaining>0 and not (q.pauseOnHover and q.notice:IsMouseOver()) then
   item.deadline=item.deadline or now+item.remaining
   clock.timed[q]=item.deadline
  else
   if item and item.deadline then
    item.remaining=max(.001,item.deadline-now)
    item.deadline=nil
   end
   clock.timed[q]=nil
  end
  Schedule(ui,clock,now)
 else
  clock.timed[q]=visible and item.remaining>0 or nil
  Schedule(ui,clock)
 end
end
local function Hover(notice) Track(notice:GetParent()) end
local function HoverClose(button) Hover(button:GetParent()) end
local function Display(q)
 local ui,notice=q._ui,q.notice
 local clock,item=ui._noticeClock,q.items[1]
 local visible=item and q:IsVisible() and not ui:IsHiding()
 clock.pending[q]=item and true or nil
 if visible then
  notice.close.targetKey=item
  notice:SetMessage(item.text)
  if q:GetHeight()~=notice:GetHeight() then q:SetHeight(notice:GetHeight()) end
 else
  notice.close.targetKey=nil
  notice:Hide()
  if not item then ui:SetText(notice.text,"") end
 end
 Track(q)
end
local function Dismiss(q,key)
 local items=q.items
 for i=1,#items do
  if key==nil or items[i].key==key then
   table.remove(items,i)
   if i==1 then Display(q) end
   return true
  end
 end
 return false
end
local function ExpireNotices(ui,clock,now)
 for q,at in pairs(clock.timed) do
  if at<=now+.00001 then
   if not q.notice:IsVisible() or ui:IsHiding() or q.pauseOnHover and q.notice:IsMouseOver() then Track(q)
   else clock.timed[q]=nil;Dismiss(q) end
  end
 end
end
local function Clock(ui)
 local clock={pending={},timed={}}
 if ui.Client:Has("timer") and ui.Client:Now() then
  clock.native=ui.Client.api.C_Timer.NewTimer
  function clock.notify(sender)
   if not clock.alarm then return end
   local now=ui.Client:Now()
   if sender~=clock.alarm and now+.00001<clock.due then return end
   if sender and sender~=clock.alarm then clock.alarm:Cancel() end
   clock.alarm,clock.due,clock.firing=nil,nil,true
   local ok,err=pcall(ExpireNotices,ui,clock,now)
   clock.firing=nil
   Schedule(ui,clock,now)
   if not ok then error(err,0) end
  end
 end
 function clock.tick(dt)
  for q in pairs(clock.timed) do
   if not q:IsVisible() or ui:IsHiding() then Display(q)
   elseif not q.pauseOnHover or not q.notice:IsMouseOver() then
    local item=q.items[1]
    item.remaining=item.remaining-dt
    if item.remaining<=0 then Dismiss(q) end
   end
  end
 end
 return clock
end
local function Push(q,text,key,duration)
 if q.released then return false end
 if type(text)~="string" or text=="" then error("expected a nonempty notification",2) end
 duration=H.Gap(q._ui,duration or q.duration)
 local items=q.items
 if key~=nil then
  for i=1,#items do
   if items[i].key==key then
    items[i].text,items[i].remaining,items[i].deadline=text,duration,nil
    if i==1 then Display(q) end
    return true
   end
  end
 end
 local full=#items==q.capacity
 if full then table.remove(items,1) end
 items[#items+1]={text=text,key=key,remaining=duration}
 if full or #items==1 then Display(q) end
 return true
end
local function Clear(q)
 wipe(q.items);Display(q)
end
local function ReleaseQueue(q)
 if q.released then return end
 q.released=true
 q._ui.fontLayouts[q]=nil
 q:SetScript("OnHide",nil);q:SetScript("OnShow",nil);q:SetScript("OnSizeChanged",nil)
 q:Clear();q:Hide();q._ui:_ReleaseColors(q)
end
local function NoticeWidth(q,w)
 if w==q.notice:GetWidth() then return end
 q.notice:SetWidth(w);Display(q)
end
local function CloseNotice(notice) Dismiss(notice:GetParent()) end
local function Count(q) return #q.items end
function F.NotificationQueue(ui,parent,options)
 local o=options or H.empty
 local q=H.Frame(ui,parent,o.width or "viewportWidth","noticeHeight")
 q._ui,q.capacity,q.duration,q.items=ui,H.Slots(o.capacity or 8),H.Gap(ui,o.duration or 4),{}
 q.pauseOnHover=o.pauseOnHover~=false
 q.notice=ui.C.Notice(q,q:GetWidth(),CloseNotice);q.notice:SetPoint("TOPLEFT")
 q.Push,q.Dismiss,q.Count,q.Clear,q.Release=Push,Dismiss,Count,Clear,ReleaseQueue
 ui._noticeClock=ui._noticeClock or Clock(ui)
 if ui._noticeClock.native and q.pauseOnHover then
  q.notice:EnableMouse(true)
  q.notice:SetScript("OnEnter",Hover);q.notice:SetScript("OnLeave",Hover)
  q.notice.close:HookScript("OnEnter",HoverClose);q.notice.close:HookScript("OnLeave",HoverClose)
 end
 q:SetScript("OnHide",Display);q:SetScript("OnShow",Display);q:SetScript("OnSizeChanged",NoticeWidth)
 q.LayoutFonts=Display;ui.fontLayouts[q]=true
 return q
end

function L.Context:_SuspendSettings()
 if self._wheelDrag then self._wheelDrag:Stop() end
 if self._popover then self._popover:Close() end
 if self._keyRecorder then self._keyRecorder:Cancel() end
 if self._reorderDrag then self._reorderDrag:CancelDrag() end
 local clock=self._noticeClock
 if clock then
  Disarm(clock)
  self.Motion:Stop(clock)
  clock.firing=true
  for q in pairs(clock.pending) do q.notice:Hide();Track(q) end
  clock.firing=nil
 end
end
function L.Context:_ResumeSettings()
 local clock=self._noticeClock
 if clock then for q in pairs(clock.pending) do Display(q) end end
end
