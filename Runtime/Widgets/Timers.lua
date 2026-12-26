local _,ns=...
local L,H=ns.LycheeUILoad,ns.LycheeWidgetTools
if not L then return end
local F,SolidColor,VertexColor=L.WidgetFactories,L._SolidColor,L._VertexColor
local min,max,ceil,floor=math.min,math.max,math.ceil,math.floor
local infinity=math.huge
local epsilon=.000001
local function IsDue(deadline,now) return not deadline or deadline<=now+epsilon end
local function Now(ui)
 local t=ui.Client:Now()
 if not H.Finite(t) then error("timers require a client clock",3) end
 return t
end
local function Key(id)
 if type(id)~="string" and not H.Finite(id) then error("expected a string or numeric timer id",3) end
 return id
end
local function Icon(value)
 if value~=nil and type(value)~="string" and not H.Finite(value) then error("invalid timer icon",3) end
 return value
end
local function Color(ui,value)
 local rgba=H.Color(ui,value)
 if #rgba~=3 and #rgba~=4 then error("expected RGB or RGBA",3) end
 for i=1,#rgba do
  local channel=rgba[i]
  if not H.Finite(channel) or channel<0 or channel>1 then error("invalid timer color channel",3) end
 end
 return rgba
end
local function Left(event,now)
 return event.held or max(0,event.finish-now)
end
local function Earlier(a,b)
 if a.left==b.left then
  if (a.held==nil)~=(b.held==nil) then return not a.held end
  return a.order<b.order
 end
 return a.left<b.left
end

local Pump
local function Stop(clock)
 clock.wake=nil
 if clock.ticker then
  local t=clock.ticker;clock.ticker,clock.interval=nil,nil;t:Cancel()
 end
 if clock.alarm then
  local alarm=clock.alarm
  clock.alarm=nil
  alarm:Cancel()
 end
 if clock.driving then
  clock.driving=nil
  clock.driver:SetScript("OnUpdate",nil);clock.driver:Hide()
 end
end
local function Tick(frame,elapsed)
 frame.delay=frame.delay-elapsed
 if frame.delay<=epsilon then
  local clock=frame.clock
  clock.wake=nil
  Pump(clock)
 end
end
local function Callback(clock)
 local function notify(sender)
  if clock.notify~=notify or not clock.alarm then return end
  local now=Now(clock.ui)
  if sender~=clock.alarm then
   if not IsDue(clock.wake,now) then return end
   if sender then clock.alarm:Cancel() end
  end
  clock.alarm,clock.wake=nil,nil
  Pump(clock,now)
 end
 return notify
end
local Schedule
local function TickerCallback(clock)
 return function()
  if not clock.ticker then return end
  local now=Now(clock.ui)
  if not IsDue(clock.wake,now) then
   -- An early callback must never expire a timer before its deadline.
   if clock.wake-now<.001 then
    local wake=clock.wake;Stop(clock);Schedule(clock,wake,now,true)
   end
   return
  end
  clock.wake=nil
  Pump(clock,now)
 end
end
Schedule=function(clock,due,now,oneShot)
 if due==infinity then
  if clock.alarm or clock.driving or clock.ticker then Stop(clock) end
  return
 end
 if due==clock.wake then return end
 local delay=max(.001,due-now)
 -- Keep a regular ticker for stable rings. If several clocks interleave,
 -- use a shared 10 ms cadence and retain each view's actual deadline.
 local interval=max(.01,delay)
 if clock.ticker and not clock.wake and delay<=.05+epsilon then
  if clock.interval<=interval+epsilon then clock.wake=due;return end
  interval=.01
 end
 if clock.alarm or clock.ticker then Stop(clock) end
 clock.wake=due
 local api=clock.ui.Client.api.C_Timer
 if not clock.fallback and not clock.noTicker and not oneShot and delay<=.05+epsilon and api and type(api.NewTicker)=="function" then
  if not clock.onTick then clock.onTick=TickerCallback(clock) end
  local ok,ticker=pcall(api.NewTicker,interval,clock.onTick)
  if ok and ticker and ticker.Cancel then clock.ticker,clock.interval=ticker,interval;return end
  clock.noTicker=true
 end
 if not clock.fallback and api and type(api.NewTimer)=="function" then
  if not clock.notify then clock.notify=Callback(clock) end
  local ok,alarm=pcall(api.NewTimer,delay,clock.notify)
  if ok and alarm and alarm.Cancel then clock.alarm=alarm;return end
  clock.fallback,clock.notify=true,nil
 end
 if not clock.driver then
  clock.driver=CreateFrame("Frame")
  clock.driver.clock=clock
 end
 clock.driver.delay=delay
 if not clock.driving then
  clock.driving=true
  clock.driver:SetScript("OnUpdate",Tick);clock.driver:Show()
 end
end

local function ReleaseEvent(set,e)
 if e.queued or set.pooled>=128 then return end
 e.id,e.owner,e.onExpire,e.label,e.icon,e.color=nil,nil,nil,nil,nil,nil
 e.link,set.free,set.pooled=set.free,e,set.pooled+1
end
local function NewEvent(set,id)
 local e=set.events[id]
 if e and not e.queued then return e end
 e=set.free
 if not e then return {} end
 set.free,set.pooled,e.link=e.link,set.pooled-1,nil
 return e
end

local function Rebuild(set,now,hidden,deferExpiry)
 local clock=set.clock
 local all,any=false,false
 local visible=set.visible
 wipe(visible)
 for view in pairs(set.views) do
  view.due=nil
  view.active=not hidden and view:IsVisible() and view:GetWidth()>0 and view:GetHeight()>0
  if view.active then
   if view.id then visible[view.id]=true else all=true end
   any=true
  elseif view.count>0 then view:Trim(0) end
 end
 local due=infinity
 local list=set.sorted
 wipe(list)
 if any then
  local paused=false
  for id,event in pairs(set.events) do
   if all or visible[id] then
    event.left=Left(event,now)
    if event.left<=0 then
     if deferExpiry then due=now
     else event.queued=true;clock.expired[#clock.expired+1]=event end
    else
     list[#list+1]=event
     if event.held then paused=true
     else due=min(due,event.finish) end
    end
   end
  end
  set.paused=paused
  if all and #list>1 then
   table.sort(list,Earlier)
   if paused then
    local held
    for i=1,#list do
     local e=list[i]
     if e.held then held=e.held
     elseif held then due=min(due,e.finish-held) end
    end
   end
  end
 end
 set.reorder,set.hidden=due,hidden
end
local function Refresh(set,now,deferExpiry)
 local clock=set.clock
 local hidden=clock.suspended or clock.ui:IsHiding()
 local reorder=set.due and IsDue(set.reorder,now)
 if reorder or not set.due or hidden~=set.hidden then
  if reorder and now<set.reorder then now=set.reorder end
  Rebuild(set,now,hidden,deferExpiry)
 end
 local due=set.reorder
 for view in pairs(set.views) do
  if view.active then
   if IsDue(view.due,now) then view.due=view:Paint(now,set.sorted) end
   due=min(due,view.due)
  end
 end
 set.due=due
end
-- One indexed minimum queue per Context. Each independent timer set
-- occupies at most one slot, even when every event is being resynced.
local function Queue(set,deadline)
 local q=set.clock.sets
 local i=set.position
 if i and deadline==set.deadline then return end
 if not deadline then
  if not i then return end
  set.position,set.deadline=nil,nil
  local last=#q
  local tail=q[last];q[last]=nil
  if last==i then return end
  set,deadline=tail,tail.deadline
 else
  i=i or #q+1
  set.deadline=deadline
 end
 local n=#q
 while i>1 do
  local parent=floor(i*.5)
  local item=q[parent]
  if item.deadline<=deadline then break end
  q[i],item.position=item,i
  i=parent
 end
 while i*2<=n do
  local child=i*2
  if child<n and q[child+1].deadline<q[child].deadline then child=child+1 end
  local item=q[child]
  if deadline<=item.deadline then break end
  q[i],item.position=item,i
  i=child
 end
 q[i],set.position=set,i
end
local function DispatchExpired(expired,now)
 local failure
 for i=1,#expired do
  local e=expired[i];expired[i]=nil
  local set=e.owner
  e.queued=nil
  if set.events[e.id]~=e then ReleaseEvent(set,e)
  elseif Left(e,now)<=epsilon then
   local id,handler=e.id,e.onExpire
   set.events[id]=nil
   ReleaseEvent(set,e)
   if not next(set.events) then Queue(set,nil) end
   if handler then
    local ok,err=pcall(handler,id,set)
    if not ok then failure=failure or err end
   end
  end
 end
 return failure
end
Pump=function(clock,stamp)
 if clock.depth then clock.pending=true;return end
 if clock.busy then clock.again=true;return end
 clock.busy=true
 local failure,dispatched
 repeat
  clock.again=false
  local now=stamp or Now(clock.ui)
  stamp=nil
  local q=clock.sets
  while q[1] and IsDue(q[1].deadline,now) do
   local set=q[1]
   local ok,err=pcall(Refresh,set,now,dispatched)
   if not ok then
    set.due=nil;Queue(set,nil)
    failure=failure or err
   elseif not next(set.events) or not next(set.views) then Queue(set,nil)
   else
    -- A callback may insert an already expired event. Give it the next
    -- timer turn, as Schedule would, instead of spinning within this pump.
    Queue(set,set.due<=now+epsilon and now+.001 or set.due)
   end
  end
  if #clock.expired>0 then
   failure=DispatchExpired(clock.expired,now) or failure
   dispatched=true
  end
  if not clock.again then Schedule(clock,q[1] and q[1].deadline or infinity,now) end
 until not clock.again
 clock.busy=false
 if failure then error(failure,0) end
end
local function Changed(set)
 local clock=set.clock
 if not next(set.views) and not set.position then return end
 Queue(set,-infinity)
 set.due=nil
 Pump(clock)
end
local function Suspend(ui,value)
 local clock=ui._timerClock
 if not clock or clock.suspended==value then return end
 clock.suspended=value
 for i=1,#clock.sets do local set=clock.sets[i];set.due,set.deadline=nil,-infinity end
 if clock.sets[1] then Pump(clock) end
end
function L.Context:_SuspendTimers() Suspend(self,true) end
function L.Context:_ResumeTimers() Suspend(self,false) end

local Set={}
Set.__index=Set
local function Clock(ui)
 if not ui._timerClock then
  ui._timerClock={ui=ui,sets={},expired={},suspended=ui:IsHiding()}
 end
 return ui._timerClock
end
function L.Context:CreateTimerSet()
 return setmetatable({clock=Clock(self),events={},views={},visible={},sorted={},serial=0,pooled=0},Set)
end
local function Batch(clock,owner,fn,...)
 if type(fn)~="function" then error("expected a timer batch function",3) end
 if not clock.depth then clock.stamp=Now(clock.ui) end
 clock.depth=(clock.depth or 0)+1
 local ok,result=pcall(fn,owner,...)
 clock.depth=clock.depth-1
 if clock.depth==0 then
  local stamp,pending=clock.stamp,clock.pending
  clock.depth,clock.stamp,clock.pending=nil,nil,nil
  if pending then Pump(clock,stamp) end
 end
 if not ok then error(result,0) end
 return result
end
function Set:Batch(fn,...) return Batch(self.clock,self,fn,...) end
function L.Context:BatchTimers(fn,...) return Batch(Clock(self),self,fn,...) end
local function Stamp(set)
 return set.clock.stamp or Now(set.clock.ui)
end
function Set:Start(id,spec)
 Key(id)
 if type(spec)~="table" then error("expected timer data",2) end
 local ui=self.clock.ui
 local now=Stamp(self)
 local start,finish,duration=spec.start,spec.finish,spec.duration
 if start~=nil and not H.Finite(start) or finish~=nil and not H.Finite(finish) then error("invalid timer endpoint",2) end
 if start and finish then
  if duration then error("specify only two of start, finish and duration",2) end
  duration=finish-start
 end
 H.Positive(duration)
 finish=finish or (start or now)+duration
 if not H.Finite(finish) or not H.Finite(finish-duration) then error("invalid timer deadline",2) end
 if spec.onExpire~=nil and type(spec.onExpire)~="function" then error("invalid onExpire handler",2) end
 local icon=Icon(spec.icon)
 local label=tostring(spec.name or "")
 if spec.group then label="["..tostring(spec.group).."] "..label end
 local color=spec.color and Color(ui,spec.color)
 local rate=H.Positive(spec.rate or 1)
 self.serial=self.serial+1
 local event=NewEvent(self,id)
 event.owner,event.id,event.order=self,id,self.serial
 event.finish,event.duration,event.held=finish,duration,nil
 event.icon,event.label,event.color,event.onExpire,event.rate=icon,label,color,spec.onExpire,rate
 self.events[id]=event
 Changed(self)
 return true
end
function Set:Remaining(id)
 local event=self.events[id]
 if event then return Left(event,Stamp(self)),event.held~=nil,event.duration end
end
function Set:Pause(id)
 local e=self.events[id]
 if not e or e.held then return false end
 local left=Left(e,Stamp(self))
 if left<=0 then return false end
 e.held=left
 Changed(self)
 return true
end
function Set:Resume(id)
 local e=self.events[id]
 if not e or not e.held then return false end
 e.finish,e.held=Stamp(self)+e.held,nil
 Changed(self)
 return true
end
function Set:Sync(id,remaining,duration)
 local e=self.events[id]
 if not e then return false end
 if not H.Finite(remaining) or remaining<0 then error("invalid remaining time",2) end
 local finish=Stamp(self)+remaining
 if not H.Finite(finish) then error("invalid timer deadline",2) end
 e.duration=H.Positive(duration or e.duration)
 e.finish=finish
 if e.held then e.held=remaining end
 Changed(self)
 return true
end
function Set:Cancel(id)
 if not self.events[id] then return false end
 ReleaseEvent(self,self.events[id])
 self.events[id]=nil
 Changed(self)
 return true
end
function Set:Clear()
 if not next(self.events) then return false end
 for _,event in pairs(self.events) do ReleaseEvent(self,event) end
 wipe(self.events)
 Changed(self)
 return true
end

-- The native cooldown owns its sweep. Only a missing/paused sweep needs a
-- Lua-drawn curtain. Keep text above the native child on a separate frame.
local function ClearSweep(row)
 if not row.nativeFinish then return end
 if row.native.Clear then pcall(row.native.Clear,row.native)
 else pcall(row.native.SetCooldown,row.native,0,0) end
 row.native:Hide()
 row.nativeFinish=nil
end
local function EnsureShade(view,row)
 if row.shade then return end
 row.shade=H.Solid(row,"ARTWORK",view.track)
 row.shade:SetPoint("TOPLEFT");row.shade:SetPoint("TOPRIGHT")
 local ui,mask=view._ui,view.sweepMask
 if mask and ui.Client:Has("mask",row.shade) then
  row.clip=row:CreateMaskTexture(nil,"ARTWORK")
  row.clip:SetTexture(mask,"CLAMPTOBLACKADDITIVE","CLAMPTOBLACKADDITIVE")
  row.clip:SetAllPoints(row);row.shade:AddMaskTexture(row.clip)
 end
end
local function Sweep(view,row,e,now)
 local native=row.native
 if native and not e.held and e.left<=e.duration+epsilon then
  local rate=e.rate or 1
  if row.nativeFinish~=e.finish or row.nativeDuration~=e.duration or row.nativeRate~=rate then
   local getTime=view._ui.Client.api.GetTime
   local start=(getTime and getTime() or now)+e.left-e.duration
   local ok=pcall(native.SetCooldown,native,start,e.duration*rate,rate)
   if ok then
    row.nativeFinish,row.nativeDuration,row.nativeRate=e.finish,e.duration,rate
    native:Show()
   else
    native:Hide()
    row.native,row.nativeFinish=nil,nil
   end
  end
 else
  ClearSweep(row)
 end
 if row.nativeFinish then
  if row.shade and row.shade:IsShown() then row.shade:Hide() end
  return false
 end
 EnsureShade(view,row)
 row.shade:SetHeight(row:GetHeight()*min(1,e.left/e.duration))
 row.shade:Show()
 return true
end
local function TintSweep(native,tint)
 native:SetSwipeColor(tint[1],tint[2],tint[3],tint[4] or 1)
end
local function PaintSwipe(view,native)
 local c,mask=view.track,view.sweepMask
 local textured=mask and view._ui.Client:Has("swipeTexture",native) and pcall(native.SetSwipeTexture,native,mask,c[1],c[2],c[3],c[4] or 1)
 if native.SetSwipeColor then
  if not textured then TintSweep(native,c) end
  L._TrackColor(native,c,TintSweep)
 end
end
local function CooldownRow(view,w,h)
 local row=H.Frame(view._ui,view,w,h)
 local ui,mask=view._ui,view.sweepMask
 if view.kind=="icon" then EnsureShade(view,row) end
 if view.useNative then
  local create=view._ui.Client.api.CreateFrame or CreateFrame
  local ok,native=pcall(create,"Cooldown",nil,row,"CooldownFrameTemplate")
  if ok and native then
   native:Hide()
   if type(native.SetCooldown)=="function" then
    row.native=native
    native:SetAllPoints(row);native:EnableMouse(false)
    if native.SetHideCountdownNumbers then native:SetHideCountdownNumbers(true) end
    if native.SetDrawBling then native:SetDrawBling(false) end
    if native.SetDrawEdge then native:SetDrawEdge(false) end
    PaintSwipe(view,native)
    if view.showTime then
     row.face=CreateFrame("Frame",nil,row);row.face:SetAllPoints(row)
     row.face:SetFrameLevel(native:GetFrameLevel()+1)
    end
   end
  end
 end
 return row
end

local function Label(view,parent,align)
 local label=view._ui.C.Text(parent,"",view.font,"text")
 label:SetWordWrap(false);label:SetJustifyH(align);label:SetShadowOffset(1,-1)
 return label
end
-- Keep exposed views and timer sets single-use. Only a compatible private
-- overlay row may be attached to another view inside the same Context.
local function TakeOverlay(view,w,h)
 local ui=view._ui
 local pool=ui._overlayPool
 if not pool then return end
 for i=#pool,1,-1 do
  local row=pool[i]
  if row.poolMask==view.sweepMask and row.poolNative==view.useNative and row.poolFont==view.font and (row.time~=nil)==view.showTime then
   pool[i]=pool[#pool];pool[#pool]=nil
   row:SetParent(view);row:SetSize(w,h)
   row:SetFrameLevel(view:GetFrameLevel()+1)
   if row.native then
    row.native:SetFrameLevel(row:GetFrameLevel()+1)
    PaintSwipe(view,row.native)
    if row.face then row.face:SetFrameLevel(row.native:GetFrameLevel()+1) end
   end
   if row.shade then SolidColor(row.shade,view.track);row.shade:Hide() end
   if row.time then
    row.time._color=nil
    VertexColor(row.tag,ui._tokens.floatingSurface)
   end
   return row
  end
 end
end
local function FreeOverlay(view)
 local row=view.rows[1]
 if not row then return end
 local ui=view._ui
 local pool=ui._overlayPool
 if not pool then pool={};ui._overlayPool=pool end
 if #pool>=128 then return end
 view.rows[1]=nil
 row:ClearAllPoints();row:SetParent(ui.parent)
 row.w,row.h,row.x,row.y,row.digits,row.imminent=nil,nil,nil,nil,nil,nil
 row.poolMask,row.poolNative,row.poolFont=view.sweepMask,view.useNative,view.font
 pool[#pool+1]=row
end
local function BindTimerArt(view,row)
 local ui,kind=view._ui,view.kind
 if kind=="ring" then
  ui:UnbindMaterials(row)
  ui:_MaterialPart(view,"ringTrack",row.track)
  for i=1,4 do ui:_MaterialPart(view,"arc",row.arcs[i]) end
  ui:_MaterialPart(view,"cap",row.start);ui:_MaterialPart(view,"cap",row.cap)
 elseif kind=="overlay" or kind=="icon" then
  ui:_MaterialPart(view,"base",row.base)
  ui:_MaterialPart(view,"tag",row.tag)
 else
  ui:_MaterialPart(view,"track",row.track)
  if row.stripe then row.stripe._skinSolid=view.color;ui:_MaterialPart(view,"stripe",row.stripe)
  else ui:_MaterialPart(view,"fill",row.fill) end
 end
end
local function SweepArt(view,src)
 local mask=src and src.file or view.originalMask
 view.sweepMask=mask
 for i=1,#view.rows do
  local row=view.rows[i]
  if row.clip then row.clip:SetTexture(mask or 130871,"CLAMPTOBLACKADDITIVE","CLAMPTOBLACKADDITIVE") end
  if row.native then
   if not mask and row.native.SetSwipeTexture then pcall(row.native.SetSwipeTexture,row.native,130871) end
   PaintSwipe(view,row.native)
  end
 end
end
local function MakeRow(view,w,h)
 local ui,kind=view._ui,view.kind
 local row
 if kind=="overlay" then row=TakeOverlay(view,w,h);if row then return row end end
 if kind=="bar" or kind=="stack" then
  row=H.Frame(ui,view,w,h)
  row.vertical=kind=="bar" and view.vertical
  row.track=H.SurfaceTexture(ui,row,"BACKGROUND",view.track);row.track:SetAllPoints()
  row.fill=H.SurfaceTexture(ui,row,"ARTWORK",view.color)
 elseif kind=="ring" then
  row=ui.C.ProgressRing(view,{size=min(w,h),track=view.track,color=view.color,round=view.round})
 elseif kind=="timeline" then
  row=H.Frame(ui,view,w,h)
  row.track=H.SurfaceTexture(ui,row,"BACKGROUND",view.track);row.track:SetAllPoints()
  row.stripe=H.Solid(row,"ARTWORK",view.color)
  row.stripe:SetPoint("LEFT",ui._tokens.stepGap,0)
 else
  row=CooldownRow(view,w,h)
 end
 row.centered=kind=="ring" or kind=="icon" or kind=="overlay" or kind=="bar" and view.vertical
 if kind~="overlay" then
  row.icon=row:CreateTexture(nil,kind=="icon" and "BACKGROUND" or "OVERLAY")
  if kind=="icon" then
   row.icon:SetAllPoints(row)
   if row.clip then row.icon:AddMaskTexture(row.clip);row.icon._lycheeMask=row.clip end
  end
 end
 if kind=="icon" then
  row.base=H.SurfaceTexture(ui,row,"BACKGROUND",ui._tokens.control);row.base:SetDrawLayer("BACKGROUND",-1);row.base:SetAllPoints()
 end
 if view.showTime then
  if kind=="icon" or kind=="overlay" then
   row.tag=H.SurfaceTexture(ui,row.face or row,"ARTWORK",ui._tokens.floatingSurface)
   row.tag:SetPoint("BOTTOM")
  end
  row.time=Label(view,row.face or row,row.centered and "CENTER" or "RIGHT")
 end
 if kind=="bar" or kind=="stack" or kind=="timeline" then
  row.title=Label(view,row,row.centered and "CENTER" or "LEFT")
 end
 return row
end
local function DigitSpan(view,row)
 local width=view.digitWidth
 if not width then
  width=ceil(view._ui.C.MeasureTextWidth(row.time,"8888")*.25)
  if width==0 then return row.time:GetStringWidth() end
  view.digitWidth=width
 end
 return width*row.digits
end
local function Arrange(view,row,w,h)
 local pad=view._ui._tokens.stepGap
 local time,title=row.time,row.title
 if row.tag then
  local width=min(w,DigitSpan(view,row)+2*pad)
  local height=min(h,view._ui:GetLineHeight(view.font)+pad)
  row.tag:SetSize(width,height);H.SurfaceShape(row.tag,width,height)
  time:SetPoint("CENTER",row.tag,"CENTER");time:SetWidth(w)
 elseif row.centered then
  local y=0
  if row.image and view.kind~="icon" then
   local size=min(w*.56,h*.32)
   row.icon:SetSize(size,size)
   row.icon:SetPoint("CENTER",0,time and h*.14 or 0)
   y=-h*.18
  end
  if time then time:SetPoint("CENTER",0,y);time:SetWidth(w) end
  if title then title:SetPoint("BOTTOM",0,pad);title:SetWidth(max(1,w-2*pad)) end
 else
  local inset=view._ui._tokens.controlInset
  local left=inset
  if row.image then
   local size=min(max(1,h-2*pad),w/3)
   row.icon:SetSize(size,size);row.icon:SetPoint("LEFT",left,0)
   left=left+size+pad
  end
  local right=inset
  if time then
   time:SetPoint("RIGHT",-inset,0)
   right=right+pad+DigitSpan(view,row)
  end
  title:SetPoint("LEFT",left,0);title:SetWidth(max(1,w-left-right))
  title:SetShown(w>left+right)
 end
end
local function Image(ui,row,icon)
 if not row.icon or row.image==icon then return false end
 row.image=icon
 if icon and ui._spriteIds[icon] then ui:SetSprite(row.icon,icon)
 elseif icon then ui:SetGameTexture(row.icon,icon)
 else row.icon:SetTexture(nil);row.icon._lycheeSheet,row.icon._lycheeSprite=nil,nil end
 row.icon:SetShown(icon~=nil)
 return true
end
local function StopTravel(row)
 local plan=row.trackMotion
 if plan then
  row.trackMotion=nil
  if row.fill then row.fw=nil end
  plan.group:Stop()
 end
end
local function Trim(view,count)
 for i=count+1,view.count do
  local row=view.rows[i]
  ClearSweep(row)
  StopTravel(row)
  if view.kind=="ring" then row:SetColor(view.color) end
  Image(view._ui,row,nil)
  if row.time then view._ui:SetText(row.time,"") end
  if row.title then view._ui:SetText(row.title,"") end
  row.id,row.units,row.tint,row.label=nil,nil,nil,nil
  row:Hide()
 end
 view.count=count
 if count==0 then view.overflow=0 end
end
local function Bar(view,row,w,h,ratio)
 local fill=row.fill
 if row.vertical then h=h*ratio else w=w*ratio end
 if row.fw==w and row.fh==h then return end
 row.fw,row.fh=w,h
 if view.reverse or not row.positioned then
  fill:SetPoint("BOTTOMLEFT",view.reverse and row.w-w or 0,view.reverse and row.h-h or 0)
  row.positioned=true
 end
 fill:SetSize(w,h);H.SurfaceShape(fill,w,h,true)
end
-- The built-in material has discrete cap aspect ratios. Between boundaries
-- scale + translation preserve the anchored edge without a Lua frame callback.
local cuts={11.5,7.5,5,3.5,2.5,1.75,1.25,1,1/1.25,1/1.75,1/2.5,1/3.5,1/5,1/7.5,1/11.5}
local function StartFill(plan,vertical,reverse,size,time)
 local scale,shift=plan[1],plan[2]
 scale:SetScaleFrom(1,1)
 scale:SetScaleTo(vertical and 1 or 0,vertical and 0 or 1)
 scale:SetDuration(time)
 local offset=(reverse and .5 or -.5)*size
 shift:SetOffset(vertical and 0 or offset,vertical and offset or 0)
 shift:SetDuration(time)
 plan.group:Play()
end
local function NativeBar(view,row,e,left,w,h)
 local fill=row.fill
 local vertical=row.vertical
 local length,cross=vertical and h or w,vertical and w or h
 local size=length*min(left/e.duration,1)
 local active=row.trackMotion
 if not active or row.finish~=e.finish or row.duration~=e.duration or row.travel~=length or row.cross~=cross then
  StopTravel(row)
  local gate=view._ui.Client
  local plan=gate:Track(fill,"_lycheeTimerFill","Scale","Translation")
  if not plan then return end
  Bar(view,row,w,h,size/length)
  if not gate:RunTrack(fill,"_lycheeTimerFill",plan,StartFill,vertical,view.reverse,size,left) then return end
  row.trackMotion,row.finish,row.duration,row.travel,row.cross=plan,e.finish,e.duration,length,cross
 end
 if fill._lycheeMaterial then return infinity end
 local sample=max(.001,size-.0001)
 H.SurfaceShape(fill,vertical and w or sample,vertical and sample or h,true)
 local ratio=sample/cross
 for i=1,#cuts do
  local boundary=cuts[i]
  if boundary<ratio then return e.finish-e.duration*boundary*cross/length end
 end
 return infinity
end
local function StartSlide(plan,vertical,distance,time)
 plan[1]:SetOffset(vertical and 0 or distance,vertical and distance or 0)
 plan[1]:SetDuration(time)
 plan.group:Play()
end
local function Position(view,row,e,x,y,left,animate)
 local slide=animate and not e.held and view.travel>0 and view.useNative and view._ui.options.nativeMotion~=false
 local axis=view.vertical and x or y
 if slide and row.trackMotion and row.finish==e.finish and row.cross==axis and row.travel==view.travel then return end
 StopTravel(row)
 if row.x~=x or row.y~=y then
  row:SetPoint("BOTTOMLEFT",view,"BOTTOMLEFT",x,y);row.x,row.y=x,y
 end
 if slide then
  local gate=view._ui.Client
  local plan=gate:Track(row,"_lycheeTimeline","Translation")
  local travel=view.travel
  local distance=(view.reverse and 1 or -1)*travel*min(1,left/view.window)
  if gate:RunTrack(row,"_lycheeTimeline",plan,StartSlide,view.vertical,distance,left) then
   row.trackMotion,row.finish,row.travel,row.cross=plan,e.finish,travel,axis
  end
 end
end
local function Display(view,index,e,now,x,y,w,h)
 local ui,kind=view._ui,view.kind
 local row=view.rows[index]
 if not row then
  row=MakeRow(view,w,h);view.rows[index]=row
  if view._lycheeSkin then BindTimerArt(view,row) end
 end
 local layout=not row.id or row.w~=w or row.h~=h
 if row.w~=w or row.h~=h then
  if row.w then row:SetSize(w,h) end
  row.w,row.h,row.fw=w,h,nil
  if row.track and (row.fill or row.stripe) then H.SurfaceShape(row.track,w,h) end
  if row.stripe then row.stripe:SetSize(ui._tokens.chartStroke,min(h*.6,ui._tokens.listMarkMax)) end
  if row.base then H.SurfaceShape(row.base,w,h) end
 end
 if not row.id then row:Show() end
 local animate=view.animate and not ui:IsReducedMotion()
 local left=Left(e,now)
 e.left=left
 if kind=="timeline" then Position(view,row,e,x,y,left,animate)
 elseif row.x~=x or row.y~=y then
  row:SetPoint("BOTTOMLEFT",view,"BOTTOMLEFT",x,y);row.x,row.y=x,y
 end
 if Image(ui,row,e.icon or view.defaultIcon) then layout=true end
 if row.title and row.label~=e.label then ui:SetText(row.title,e.label);row.label=e.label end
 local due=infinity
 if row.time then
  local units=max(1,ceil((left-epsilon)*view.scale))
  if row.units~=units then
   row.units=units
   local text=view.scale==1 and H.UnitLabel(units) or string.format(view.format,units/view.scale)
   ui:SetText(row.time,text)
   if not row.centered or row.tag then
    local digits=max(view.scale==1 and 2 or 4,#text)
    if row.digits~=digits then row.digits=digits;layout=true end
   end
  end
  due=e.finish-(units-1)/view.scale
 end
 if layout then Arrange(view,row,w,h) end
 local imminent=left<=view.imminent+epsilon
 local color=imminent and view.warning or e.color or view.color
 if row.tint~=color then
  if kind=="ring" then row:SetColor(color)
  elseif row.stripe then SolidColor(row.stripe,color)
  elseif row.fill then VertexColor(row.fill,color) end
  row.tint=color
 end
 if row.time and row.imminent~=imminent then
  row.imminent=imminent;ui:Color(row.time,imminent and view.warning or ui._tokens.text)
 end
 if not imminent and (row.time or row.fill or row.stripe or kind=="ring") then
  due=min(due,e.finish-view.imminent)
 end
 local steps
 if kind=="overlay" or kind=="icon" then
  if Sweep(view,row,e,now) then steps=h end
 elseif kind=="ring" then
  row:SetValue(min(left,e.duration),e.duration);steps=100
 elseif row.fill then
  local change
  if animate and view.useNative and ui.options.nativeMotion~=false and not e.held and left<=e.duration+epsilon and left>epsilon and row.fill.CreateAnimationGroup then
   change=NativeBar(view,row,e,left,w,h)
  end
  if change then due=min(due,change)
  else
   StopTravel(row)
   Bar(view,row,w,h,min(left/e.duration,1));steps=row.vertical and h or w
  end
 end
 row.id=e.id
 if e.held then return infinity end
 if steps then
  if left>e.duration+epsilon then due=min(due,e.finish-e.duration)
  elseif animate then due=min(due,now+max(1/30,e.duration/steps)) end
 end
 return due
end
local function Single(view,now)
 local e=view.timers.events[view.id]
 if not e or Left(e,now)<=0 then Trim(view,0);return infinity end
 local due=Display(view,1,e,now,0,0,view:GetWidth(),view:GetHeight())
 view.count=1
 return due
end

local function Signal(view)
 if view.timers and (view.count>0 or next(view.timers.events)) then Changed(view.timers) end
end
local function LayoutFonts(view)
 view.digitWidth=nil
 for i=1,view.count do
  local row=view.rows[i]
  Arrange(view,row,row.w,row.h)
 end
end
local function Release(view)
 local set=view.timers
 if not set then return end
 view.timers=nil
 view._ui.fontLayouts[view]=nil
 set.views[view]=nil
 Trim(view,0)
 if view._lycheeSkin then view._ui:UnbindMaterials(view) end
 view:Hide();view._ui:_ReleaseColors(view)
 if view.kind=="overlay" then FreeOverlay(view) end
 if view.owned and not next(set.views) then set:Clear()
 else Changed(set) end
end
local function Control(method)
 return function(view,...)
  local set=view.timers
  if not set then return false end
  if view.id then return method(set,view.id,...) end
  return method(set,...)
 end
end
local controls={Start=Control(Set.Start),Pause=Control(Set.Pause),Resume=Control(Set.Resume),
 Sync=Control(Set.Sync),Cancel=Control(Set.Cancel),Remaining=Control(Set.Remaining)}
local ClearSet=Control(Set.Clear)
local function SetCooldown(view,start,duration,rate)
 if duration==0 then return view:Clear() end
 if not H.Finite(start) then error("invalid cooldown start",2) end
 rate=H.Positive(rate or 1)
 if not view.cooldownSpec then view.cooldownSpec={} end
 local spec=view.cooldownSpec
 spec.start,spec.duration,spec.rate=start,H.Positive(duration)/rate,rate
 return view:Start(spec)
end
local function View(ui,parent,o,kind,w,h,paint)
 local set=o.timers or ui:CreateTimerSet()
 if getmetatable(set)~=Set or set.clock.ui~=ui then error("expected a timer set from this context",3) end
 local precision=o.precision or 0
 if precision~=0 and precision~=1 and precision~=2 then error("expected precision 0, 1 or 2",3) end
 local f=H.Frame(ui,parent,w,h)
 f.kind,f._ui,f.owned=kind,ui,not o.timers
 f.timers,f.rows,f.count,f.overflow=set,{},0,0
 f.vertical,f.reverse,f.round=o.vertical,o.reverse,o.round
 f.showTime,f.animate,f.useNative=o.showTime~=false,o.animate~=false,o.native~=false
 if (kind=="icon" or kind=="overlay") and o.round~=false and ui._tokens.iconRadius>0 then
  local source=parent._ui==ui and parent.icon
  f.sweepMask=type(source)=="table" and source._lycheeMaskTexture or ui._defaultIconMask or ui:GetMaskPath(ui._tokens.iconRadius)
 end
 f.scale,f.format=10^precision,"%."..precision.."f"
 f.font=o.font or ((kind=="bar" or kind=="stack" or kind=="ring") and "label" or "caption")
 ui:GetFontSize(f.font)
 f.color=Color(ui,o.color or "primary")
 f.warning=Color(ui,o.warning or "warning")
 f.imminent=H.Gap(ui,o.imminent or 5)
 f.track=Color(ui,o.track or ((kind=="icon" or kind=="overlay") and "floatingSurface" or kind=="ring" and "track" or "control"))
 if ui._materials or o.materials or o.texture or o.trackTexture then
  local name=kind=="bar" and "TimerBar" or kind=="ring" and "TimerRing" or kind=="icon" and "TimerIcon" or kind=="overlay" and "CooldownOverlay" or kind=="stack" and "TimerStack" or "EventTimeline"
  ui:BindMaterials(f,name,{},o.materials)
  if kind=="icon" or kind=="overlay" then f.originalMask=f.sweepMask;ui:_MaterialPart(f,"mask",f,SweepArt) end
  if o.texture then ui:SetMaterial(f,"fill",o.texture) end
  if o.trackTexture then ui:SetMaterial(f,"track",o.trackTexture) end
 end
 f.Paint,f.Trim,f.Release,f.LayoutFonts=paint or Single,Trim,Release,LayoutFonts
 for name,method in pairs(controls) do f[name]=method end
 if not paint then
  f.id=Key(o.id or "timer")
  f.Clear=f.Cancel
 else f.Clear=ClearSet end
 return f
end
local function Attach(f)
 f.timers.views[f]=true
 f._ui.fontLayouts[f]=true
 f:HookScript("OnShow",Signal);f:HookScript("OnHide",Signal)
 f:HookScript("OnSizeChanged",Signal)
 Signal(f)
 return f
end
function F.TimerBar(ui,parent,options)
 local o=options or H.empty
 return Attach(View(ui,parent,o,"bar",o.width or (o.vertical and "ringSize" or "tooltipWidth"),
  o.height or (o.vertical and "progressWidth" or "sectionHeight")))
end
function F.TimerRing(ui,parent,options)
 local o=options or H.empty
 local size=o.size or "ringSize"
 return Attach(View(ui,parent,o,"ring",size,size))
end
function F.TimerIcon(ui,parent,options)
 local o=options or H.empty
 local size=o.size or "imageSize"
 local f=View(ui,parent,o,"icon",size,size)
 f.defaultIcon=Icon(o.icon)
 f.SetCooldown=SetCooldown
 return Attach(f)
end
function F.CooldownOverlay(ui,parent,options)
 local f=View(ui,parent,options or H.empty,"overlay",max(1,parent:GetWidth()),max(1,parent:GetHeight()))
 f:SetAllPoints(parent)
 f.SetCooldown=SetCooldown
 return Attach(f)
end

local function Stack(view,now,list)
 local width,height=view:GetWidth(),view:GetHeight()
 local pitch=view.rowHeight+view.gap
 local count=min(view.capacity,#list,floor((height+view.gap)/pitch))
 local due=infinity
 for i=1,count do
  local offset=(i-1)*pitch
  local y=view.up and offset or height-offset-view.rowHeight
  due=min(due,Display(view,i,list[i],now,0,y,width,view.rowHeight))
 end
 Trim(view,count)
 view.overflow=#list-count
 return due
end
function F.TimerStack(ui,parent,options)
 local o=options or H.empty
 local capacity=H.Slots(o.capacity or 8)
 local rowHeight,gap=H.Measure(ui,o.rowHeight or "sectionHeight"),H.Gap(ui,o.gap or "controlGap")
 local f=View(ui,parent,o,"stack",o.width or "tooltipWidth",capacity*(rowHeight+gap)-gap,Stack)
 f.capacity,f.rowHeight,f.gap,f.up=capacity,rowHeight,gap,o.up
 return Attach(f)
end

local function Axis(view)
 local w,h=view:GetWidth(),view:GetHeight()
 local vertical=view.vertical
 local size=min(view.itemSize,vertical and h or w)
 local travel=(vertical and h or w)-size
 local cross=vertical and w or h
 local gutter=min(view.gutter,cross*.4)
 local pitch=(cross-gutter)/view.lanes
 view.travel,view.extent,view.inset,view.pitch=travel,size,gutter,pitch
 if vertical then
  view.line:SetPoint("BOTTOMLEFT",gutter-1,size*.5)
  view.line:SetSize(1,max(1,travel))
 else
  view.line:SetPoint("BOTTOMLEFT",size*.5,gutter-1)
  view.line:SetSize(max(1,travel),1)
 end
 for i=1,3 do
  local p=size*.5+travel*(view.reverse and 3-i or i-1)*.5
  local mark=view.marks[i]
  if vertical then
   mark:SetPoint("RIGHT",view,"BOTTOMLEFT",gutter-4,p)
   mark.tick:SetPoint("RIGHT",view,"BOTTOMLEFT",gutter,p)
  else
   mark:SetPoint("TOP",view,"BOTTOMLEFT",p,gutter-4)
   mark.tick:SetPoint("TOP",view,"BOTTOMLEFT",p,gutter)
  end
  mark:SetShown(i~=2 or travel>=80)
  mark.tick:SetShown(mark:IsShown())
 end
end
local function Timeline(view,now,list)
 local count,overflow,due=0,0,infinity
 local size,travel,pitch=view.extent,view.travel,view.pitch
 local cross=min(pitch,max(1,pitch-view.gap))
 local ends=view.ends
 wipe(ends)
 for i=1,#list do
  local e=list[i]
  local left=Left(e,now)
  if left>view.window+epsilon then
   if not e.held then due=min(due,e.finish-view.window);break end
  elseif count>=view.capacity then
   overflow=overflow+1
  else
   local distance=travel*min(1,left/view.window)
   local lane=1
   while ends[lane] and ends[lane]>distance+epsilon do lane=lane+1 end
   if lane>view.lanes then overflow=overflow+1
   else
    ends[lane]=distance+size+view.gap
    count=count+1
    local p=view.reverse and travel-distance or distance
    local offset=view.inset+(lane-1)*pitch+(pitch-cross)*.5
    local x,y,w,h=p,offset,size,cross
    if view.vertical then x,y,w,h=offset,p,cross,size end
    due=min(due,Display(view,count,e,now,x,y,w,h))
    if not view.rows[count].trackMotion and not e.held and view.animate and travel>0 and not view._ui:IsReducedMotion() then
     due=min(due,now+max(1/30,view.window/travel))
    end
   end
  end
 end
 Trim(view,count)
 view.overflow=overflow
 return due
end
function F.EventTimeline(ui,parent,options)
 local o=options or H.empty
 local f=View(ui,parent,o,"timeline",o.width or (o.vertical and "viewportWidth" or "breakSm"),
  o.height or (o.vertical and "viewportWidth" or "feedbackHeight"),Timeline)
 f.window=H.Positive(o.window or 30)
 f.lanes,f.capacity=H.Slots(o.lanes or 2),H.Slots(o.capacity or 64)
 f.itemSize=H.Measure(ui,o.itemSize or (f.vertical and "sectionHeight" or "progressWidth"))
 f.gap=H.Gap(ui,o.gap or "stepGap")
 f.gutter=f.vertical and ui._tokens.compactHeight or ui._tokens.tableHeight
 f.line=H.Solid(f,"BACKGROUND",ui._tokens.outline)
 f.ends,f.marks={},{}
 for i=1,3 do
  local mark=ui.C.Text(f,string.format("%g",f.window*(i-1)*.5),"caption","muted")
  mark.tick=H.Solid(f,"BACKGROUND",ui._tokens.muted)
  if f.vertical then mark.tick:SetSize(3,1) else mark.tick:SetSize(1,3) end
  f.marks[i]=mark
 end
 Axis(f);f:HookScript("OnSizeChanged",Axis)
 return Attach(f)
end
