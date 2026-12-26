local _,private=...
local Library=private.LycheeUILoad
if not Library then return end
local function curve(p) return p*(2-p) end
-- Native tracks are cached on their owning region. They keep no Context or
-- callback after Stop. Finite tracks settle through one OnFinished dispatch.
local function FinishTrack(group)
 local region=group:GetParent()
 local plan=region and region._lycheeActiveMotion
 if plan and plan.group==group and plan.owner then plan.owner:_FinishTrack(region) end
end
local function Opacity(a,from,to,duration,curveName)
 a:SetFromAlpha(from);a:SetToAlpha(to);a:SetDuration(duration)
 if curveName then a:SetSmoothing(curveName) end
end
local function StartTrack(p,kind,t,duration,from,to,dx,dy)
 local group,a,b,c=p.group,p[1],p[2],p[3]
 if kind=="spin" then
  a:SetRadians(-2*math.pi);a:SetDuration(duration)
  group:SetLooping("REPEAT")
 elseif kind=="busy" then
  local low=t.busyAlpha
  local mid=(1+low)*.5
  a:SetOrder(1);b:SetOrder(2);c:SetOrder(3)
  Opacity(a,mid,1,duration*.25,"OUT")
  Opacity(b,1,low,duration*.5,"IN_OUT")
  Opacity(c,low,mid,duration*.25,"IN")
  group:SetLooping("REPEAT")
 elseif kind=="waiting" then
  duration=duration*.5
  a:SetScaleFrom(1,1);a:SetScaleTo(1+t.waitingWidth,1-t.waitingHeight)
  a:SetDuration(duration);a:SetSmoothing("IN_OUT")
  b:SetOffset(dx,dy);b:SetDuration(duration);b:SetSmoothing("IN_OUT")
  Opacity(c,t.waitingAlpha,1,duration,"IN_OUT")
  group:SetLooping("BOUNCE")
 else
  if not group.GetProgress or not group.GetParent then error("interruptible track unavailable") end
  group:SetScript("OnFinished",FinishTrack)
  Opacity(a,from,to,duration,"OUT")
  if kind=="reveal" then b:SetOffset(dx,dy);b:SetDuration(duration);b:SetSmoothing("OUT") end
 end
 p.kind,p.duration,p.from,p.to=kind,duration,from,to
 group:Play()
end
local function OwnerHidden(owner)
 for manager in pairs(owner._lycheeMotionUsers) do manager:OwnerHidden(owner) end
end
local function Observe(manager,owner)
 if not owner or not owner.HookScript then return end
 local users=owner._lycheeMotionUsers
 if not users then
  if owner.HasScript and not owner:HasScript("OnHide") then return end
  users=setmetatable({},{__mode="k"})
  owner._lycheeMotionUsers=users
  owner:HookScript("OnHide",OwnerHidden)
 end
 users[manager]=true
end
function Library.CreateMotion(UI)
-- 单一驱动;switches/alphas 记录进行中动画的终值,StopAll 据此落终态不留残影。
local T,client=UI._tokens,UI.Client
local presenceKey={}
local weak={__mode="k"}
local M = {jobs={}, jobIds={}, nextJobId=0, startTimes={}, stops={}, switches={}, alphas={}, alphaFinishes={}, colors={}, placements={},reveals=setmetatable({},weak),rects=setmetatable({},weak),selections=setmetatable({},weak),waiting={},busy={},spins={},tickBuffer={}}
local function Pixel(value,scale) return math.floor(value*scale+.5)/scale end
local function PlaceReveal(state,region,x,y,alpha)
 local scale=region:GetEffectiveScale()
 x,y=Pixel(x,scale),Pixel(y,scale)
 if state.x~=x or state.y~=y then
  region:SetPoint(state[1],state[2],state[3],x,y);state.x,state.y=x,y
 end
 if region:GetAlpha()~=alpha then region:SetAlpha(alpha) end
end
local function PlaceRect(state,region,x,y,width,height)
 local scale=region:GetEffectiveScale()
 x,y,width,height=Pixel(x,scale),Pixel(y,scale),Pixel(width,scale),Pixel(height,scale)
 if state.x~=x or state.y~=y then
  region:SetPoint("TOPLEFT",region:GetParent(),"TOPLEFT",x,y);state.x,state.y=x,y
 end
 if state.width~=width or state.height~=height then
  region:SetSize(width,height);state.width,state.height=width,height
 end
end
-- Idle weak-key values must not retain the region or its parent in Lua 5.1.
local function RectStep(dt,state)
 state.elapsed=math.min(state.duration,state.elapsed+dt)
 local p=state.duration==0 and 1 or curve(state.elapsed/state.duration)
 PlaceRect(state,state.region,state.fromX+(state.toX-state.fromX)*p,state.fromY+(state.toY-state.fromY)*p,state.fromWidth+(state.toWidth-state.fromWidth)*p,state.fromHeight+(state.toHeight-state.fromHeight)*p)
 return state.elapsed==state.duration
end
local function RevealStep(dt,region)
 local state=M.placements[region]
 state.elapsed=math.min(state.duration,state.elapsed+dt)
 local p=state.duration==0 and 1 or curve(state.elapsed/state.duration)
 PlaceReveal(state,region,state.fromX+(state[4]-state.fromX)*p,state.fromY+(state[5]-state.fromY)*p,state.fromAlpha+(1-state.fromAlpha)*p)
 return state.elapsed==state.duration
end
local function PlaceSelection(region,alpha)
 if region:GetAlpha()~=alpha then region:SetAlpha(alpha) end
 if alpha==0 and not region._selMotion and region:IsShown() then region:Hide() end
end
local function RestoreWaiting(region,saved)
 region:SetSize(saved.width,saved.height);region:SetAlpha(saved.alpha)
 region:ClearAllPoints();if saved.point[1] then region:SetPoint(unpack(saved.point)) end
end
local function Drive(_, elapsed)
 M:Tick(elapsed,next(M.startTimes) and client:Now() or nil)
end
function M:OwnerHidden(owner)
 for texture,parent in pairs(M.spins) do
  if parent==owner or texture==owner then M:Stop(texture) end
 end
 for region in pairs(M.busy) do
  if region==owner or region:GetParent()==owner then M:Stop(region) end
 end
 for region in pairs(M.waiting) do
  if region==owner or region:GetParent()==owner then M:Stop(region) end
 end
 if M.tracks then
  for region in pairs(M.tracks) do
   if region==owner or region:GetParent()==owner then M:_FinishTrack(region,true) end
  end
 end
end
local function Native(region,slot,plan,kind,duration,from,to,dx,dy,token)
 if not plan or duration<=0 or region._lycheeActiveMotion then return end
 if not client:RunTrack(region,slot,plan,StartTrack,kind,T,duration,from,to,dx,dy) then return end
 if not M.tracks then M.tracks={} end
 if UI._tokenLive then plan.token,plan.baseDuration=token,duration end
 plan.owner=M;M.tracks[region]=plan;region._lycheeActiveMotion=plan
 Observe(M,region);Observe(M,region:GetParent())
 return true
end
local function StopTrack(region,plan,finish)
 local progress
 if plan.kind=="fade" or plan.kind=="reveal" then
  progress=finish and 1 or curve(math.max(0,math.min(1,plan.group:GetProgress())))
 end
 M.tracks[region]=nil;plan.owner=nil;region._lycheeActiveMotion=nil
 plan.group:Stop()
 if progress then
  local alpha=plan.from+(plan.to-plan.from)*progress
  if plan.kind=="reveal" then
   local s=M.placements[region]
   PlaceReveal(s,region,s.fromX+(s[4]-s.fromX)*progress,s.fromY+(s[5]-s.fromY)*progress,alpha)
  else region:SetAlpha(alpha) end
 end
end
function M:_FinishTrack(region,cancel)
 local plan=self.tracks[region]
 if not plan then return end
 local finished=self.alphaFinishes[region]
 StopTrack(region,plan,true)
 self:Stop(region,true)
 if finished and not cancel then finished() end
end
function M:Start(key, job, onStop)
 if self.tracks and self.tracks[key] then self:Stop(key,true) end
 if not self.driver then self.driver=CreateFrame("Frame") end
 local previousStop=self.stops[key]
 self.jobs[key]=job
 self.stops[key]=onStop
 self.nextJobId=self.nextJobId+1;self.jobIds[key]=self.nextJobId
 self.startTimes[key]=client:Now()
 if not self.running then
  self.running=true;self.driver:SetScript("OnUpdate",Drive);self.driver:Show()
 end
 if previousStop then previousStop() end
end
function M:IsRunning(key) return self.jobs[key]~=nil or self.tracks~=nil and self.tracks[key]~=nil end
function M:Stop(key,keepRect)
 if self.tracks and self.tracks[key] then StopTrack(key,self.tracks[key],false) end
 local rect=not keepRect and self.rects[key]
 if rect then self:Stop(rect) end
 if not self.jobs[key] and not self.waiting[key] and not self.busy[key] and not self.spins[key]
    and not self.placements[key] and not self.alphas[key] and not self.colors[key] and not self.switches[key]
    and key~=presenceKey and not self.stops[key] then return end
 local onStop=self.stops[key]
 if self.jobs[key]==RectStep then key.region=nil end
 if self.placements[key] then self.placements[key][2]=nil end
 self.jobs[key]=nil;self.stops[key]=nil
 self.jobIds[key]=nil
 self.startTimes[key]=nil
 if key==presenceKey then self.presenceFinished=nil end
 if self.waiting[key] then RestoreWaiting(key,self.waiting[key]);self.waiting[key]=nil end
 if self.busy[key] then key:SetAlpha(self.busy[key]);self.busy[key]=nil end
 if self.spins[key] then key:SetRotation(0);self.spins[key]=nil end
 self.switches[key]=nil;self.alphas[key]=nil;self.alphaFinishes[key]=nil;self.colors[key]=nil;self.placements[key]=nil
 if self.running and not next(self.jobs) then
  self.running=false;self.driver:SetScript("OnUpdate",nil);self.driver:Hide()
 end
 if onStop then onStop() end
end

-- refresh-spin: 900ms linear clockwise, only while the caller is busy.
function M:Spin(region,enabled,period)
 local texture=region._lycheeTexture or region
 if not enabled or UI:IsReducedMotion() then self:Stop(texture);texture:SetRotation(0);return end
 if self.spins[texture] then return end
 local token=period==nil and "spinPeriod" or type(period)=="string" and period
 if token then period=UI:ResolveValue(token) end
 local owner=region._lycheeTexture and region or region:GetParent()
 self:Stop(texture);self.spins[texture]=owner or true
 Observe(M,owner);Observe(M,texture)
 if texture.IsVisible and not texture:IsVisible() then self:Stop(texture);return end
 if UI.options.nativeMotion~=false and type(UI.options.reducedMotion)~="function" and Native(texture,"_lycheeSpin",client:Track(texture,"_lycheeSpin","Rotation"),"spin",period or T.spinPeriod,nil,nil,nil,nil,token) then return end
 local elapsed=0
 self:Start(texture,function(dt)
  if UI:IsReducedMotion() then self:Spin(texture,false);return true end
  local cycle=token and T[token] or period or T.spinPeriod
  elapsed=(elapsed+dt/cycle)%1;texture:SetRotation(-2*math.pi*elapsed)
 end)
end

-- One owner moves and fades; child geometry and hit targets are not animated.
function M:Reveal(region,point,parent,relative,x,y,dx,dy,duration)
 local token=duration==nil and "revealDuration" or type(duration)=="string" and duration
 duration=token and T[token] or duration or T.revealDuration
 if duration==0 or UI:IsReducedMotion() or UI:IsHiding() or region.IsVisible and not region:IsVisible() then
  self:Stop(region)
  local scale=region:GetEffectiveScale()
  region:ClearAllPoints();region:SetPoint(point,parent,relative,Pixel(x,scale),Pixel(y,scale))
  if region:GetAlpha()~=1 then region:SetAlpha(1) end
  return
 end
 local state=self.reveals[region]
 if not state then state={step=RevealStep};self.reveals[region]=state end
 local track=self.tracks and self.tracks[region]
 local active=self.jobs[region]==state.step or track and track.kind=="reveal"
 local currentPoint,currentParent,currentRelative,currentX,currentY=region:GetPoint()
 local sameAnchor=active and state[1]==point and state[2]==parent and state[3]==relative
  and currentPoint==point and currentParent==parent and currentRelative==relative and region:GetNumPoints()==1
 local relaid=false
 if sameAnchor then
  -- Reconcile caller layout at the public entry; ticks retain the pixel cache.
  local scale=region:GetEffectiveScale()
  currentX,currentY=Pixel(currentX,scale),Pixel(currentY,scale)
  relaid=state.x~=currentX or state.y~=currentY
  state.x,state.y=currentX,currentY
 end
 if sameAnchor and not relaid and state[4]==x and state[5]==y and duration~=0 and not UI:IsReducedMotion() then return end
 local fromX,fromY,fromAlpha=x+(dx or 0),y+(dy or 0),.35
 if sameAnchor and track and not relaid then
  self:Stop(region)
  fromX,fromY,fromAlpha=state.x,state.y,region:GetAlpha()
 else
  if sameAnchor then fromX,fromY,fromAlpha=state.x,state.y,region:GetAlpha() end
  self:Stop(region)
 end
 state[1],state[2],state[3],state[4],state[5]=point,parent,relative,x,y
 if not sameAnchor then region:ClearAllPoints();state.x,state.y=nil,nil end
 state.fromX,state.fromY,state.fromAlpha=fromX,fromY,fromAlpha
 if UI._tokenLive then state.token=token end
 state.elapsed,state.duration=0,duration or T.revealDuration
 PlaceReveal(state,region,fromX,fromY,fromAlpha)
 self.placements[region]=state
 self.alphas[region]=1
 -- Mouse-enabled roots must move their actual hit rect at each step.
 if UI.options.nativeMotion~=false and (not region.IsMouseEnabled or not region:IsMouseEnabled())
  and Native(region,"_lycheeReveal",client:Track(region,"_lycheeReveal","Alpha","Translation"),"reveal",duration,fromAlpha,1,x-fromX,y-fromY,token) then return end
 self:Start(region,state.step)
end
function M:FinishPlacement(region)
 local target=self.placements[region]
 if target and self.tracks and self.tracks[region] then self:_FinishTrack(region,true);return end
 if target then PlaceReveal(target,region,target[4],target[5],1) end
 self:Stop(region)
end
-- Passive highlight geometry owns a separate job key, so its opacity/color
-- transition can run on the same region without cancelling the movement.
function M:Rect(region,x,y,width,height,duration)
 duration=duration or T.revealDuration
 local state=self.rects[region]
 if not state then state={step=RectStep};self.rects[region]=state end
 local scale=region:GetEffectiveScale()
 local parent=region:GetParent()
 local point,anchor,relative,currentX,currentY=region:GetPoint()
 if point~="TOPLEFT" or anchor~=parent or relative~="TOPLEFT" or region:GetNumPoints()~=1 then
  self:Stop(state);state.x,state.y,state.width,state.height=nil,nil,nil,nil
  region:ClearAllPoints()
 elseif state.x then
  -- Callers may re-layout a reusable region between transitions. Reconcile at
  -- the entry point; animation ticks still write only changed physical pixels.
  currentX,currentY=Pixel(currentX,scale),Pixel(currentY,scale)
  local currentWidth,currentHeight=Pixel(region:GetWidth(),scale),Pixel(region:GetHeight(),scale)
  if state.x~=currentX or state.y~=currentY or state.width~=currentWidth or state.height~=currentHeight then
   self:Stop(state);state.x,state.y,state.width,state.height=currentX,currentY,currentWidth,currentHeight
  end
 end
 x,y,width,height=Pixel(x,scale),Pixel(y,scale),Pixel(width,scale),Pixel(height,scale)
 local same=state.toX==x and state.toY==y and state.toWidth==width and state.toHeight==height
 if same and duration~=0 and not UI:IsReducedMotion() and (self.jobs[state] or (state.x==x and state.y==y and state.width==width and state.height==height)) then return end
 self:Stop(state)
 state.toX,state.toY,state.toWidth,state.toHeight=x,y,width,height
 if not state.x or duration==0 or UI:IsReducedMotion() or (state.x==x and state.y==y and state.width==width and state.height==height) then
  PlaceRect(state,region,x,y,width,height);return
 end
 state.fromX,state.fromY,state.fromWidth,state.fromHeight=state.x,state.y,state.width,state.height
 state.elapsed,state.duration=0,duration or T.revealDuration
 state.region=region
 self:Start(state,state.step)
end
function M:FinishRect(region)
 local state=self.rects[region]
 if not state then return end
 PlaceRect(state,region,state.toX,state.toY,state.toWidth,state.toHeight);self:Stop(state)
end
function M:Busy(region,enabled)
 self:Stop(region)
 region:SetShown(enabled)
 if not enabled then return end
 if region.IsVisible and not region:IsVisible() then return end
 Observe(M,region);Observe(M,region:GetParent())
 self.busy[region]=region:GetAlpha()
 if UI:IsReducedMotion() then region:SetAlpha(1);return end
 if UI.options.nativeMotion~=false and Native(region,"_lycheeBusy",client:Track(region,"_lycheeBusy","Alpha","Alpha","Alpha"),"busy",T.busyPeriod,nil,nil,nil,nil,"busyPeriod") then return end
 local elapsed=0
 self:Start(region,function(dt)
  elapsed=(elapsed+dt/T.busyPeriod)%1
  region:SetAlpha(T.busyAlpha+(1-T.busyAlpha)*(.5+.5*math.sin(elapsed*math.pi*2)))
 end)
end
-- Waiting changes only the supplied region while the caller enables it.
function M:Waiting(region,enabled)
 self:Stop(region);region:SetShown(enabled)
 if not enabled then return end
 if region.IsVisible and not region:IsVisible() then return end
 Observe(M,region);Observe(M,region:GetParent())
 local saved={width=region:GetWidth(),height=region:GetHeight(),alpha=region:GetAlpha(),point={region:GetPoint()}}
 self.waiting[region]=saved
 if UI:IsReducedMotion() then return end
 if UI.options.nativeMotion~=false and region:GetNumPoints()==1 then
  local point=saved.point[1]
  local dx=(point:find("LEFT") and 1 or point:find("RIGHT") and -1 or 0)*saved.width*T.waitingWidth*.5
  local dy=(point:find("TOP") and 1 or point:find("BOTTOM") and -1 or 0)*saved.height*T.waitingHeight*.5+T.waitingOffset
  if Native(region,"_lycheeWaiting",client:Track(region,"_lycheeWaiting","Scale","Translation","Alpha"),"waiting",T.waitingPeriod,nil,nil,dx,dy,"waitingPeriod") then return end
 end
 local elapsed,placed=0,false
 self:Start(region,function(dt)
  elapsed=(elapsed+dt/T.waitingPeriod)%1;local wave=.5-.5*math.cos(elapsed*math.pi*2)
  region:SetSize(saved.width*(1+T.waitingWidth*wave),saved.height*(1-T.waitingHeight*wave));region:SetAlpha(T.waitingAlpha+(1-T.waitingAlpha)*wave)
  if not placed then region:ClearAllPoints();placed=true end
  if saved.point[1] then region:SetPoint(saved.point[1],saved.point[2],saved.point[3],saved.point[4],saved.point[5]+wave*T.waitingOffset) end
 end)
end
function M:Count()
 local count=0
 for _ in pairs(self.jobs) do count=count+1 end
 if self.tracks then for _ in pairs(self.tracks) do count=count+1 end end
 return count
end
-- Cache only numbers and a scratch color. In particular, no value in this
-- weak-key map holds a region, its owner, a completion function or a palette.
local tweens=setmetatable({},{__mode="k"})
local function ColorStep(dt,panel)
 local s=tweens[panel]
 local elapsed=s.elapsed+dt
 local target=M.colors[panel]
 if elapsed>=s.duration then
  M.colors[panel]=nil
  panel:SetColor(target)
  return true
 end
 s.elapsed=elapsed
 local p=curve(elapsed/s.duration)
 local value=s.value
 value[1]=s.r+(target[1]-s.r)*p
 value[2]=s.g+(target[2]-s.g)*p
 value[3]=s.b+(target[3]-s.b)*p
 value[4]=s.a+((target[4] or 1)-s.a)*p
 panel:SetColor(value)
end
local function AlphaStep(dt,region)
 local s=tweens[region]
 local elapsed=s.elapsed+dt
 local target=M.alphas[region]
 if elapsed>=s.duration then
  local finished=M.alphaFinishes[region]
  M.alphas[region],M.alphaFinishes[region]=nil,nil
  region:SetAlpha(target)
  if finished then finished() end
  return true
 end
 s.elapsed=elapsed
 region:SetAlpha(s.from+(target-s.from)*curve(elapsed/s.duration))
end
local function SelectionStep(dt,region)
 local state=M.selections[region]
 state.elapsed=math.min(state.duration,state.elapsed+dt)
 local p=state.duration==0 and 1 or curve(state.elapsed/state.duration)
 PlaceSelection(region,state.from+(state.target-state.from)*p)
 return state.elapsed==state.duration
end
local function RunTasks(snapshot,count,elapsed,now)
 for i=1,count,3 do
  local key,job,jobId=snapshot[i],snapshot[i+1],snapshot[i+2]
  snapshot[i],snapshot[i+1],snapshot[i+2]=nil,nil,nil
  if M.jobIds[key]==jobId then
   local started=M.startTimes[key];M.startTimes[key]=nil
   -- OnUpdate elapsed covers the entire frame, including work before a new
   -- task existed. Only its first driver tick needs this lifetime clamp.
   local dt=now and started and math.max(0,math.min(elapsed,now-started)) or elapsed
   local finished
   if job==ColorStep or job==AlphaStep or job==SelectionStep or job==RevealStep or job==RectStep then finished=job(dt,key) else finished=job(dt) end
   if finished and M.jobIds[key]==jobId then M:Stop(key,true) end
  end
 end
end
function M:Tick(elapsed,now)
 local nested=self.ticking
 local snapshot,count=nested and {} or self.tickBuffer,0
 for key,job in pairs(self.jobs) do
  count=count+3;snapshot[count-2],snapshot[count-1],snapshot[count]=key,job,self.jobIds[key]
 end
 self.ticking=true
 local ok,message=pcall(RunTasks,snapshot,count,elapsed,now)
 self.ticking=nested
 if not ok then
  for index=1,count do snapshot[index]=nil end
  error(message,0)
 end
end
function M:Alpha(region,target,duration,initial,finished)
 local token=type(duration)=="string" and duration
 if token then duration=T[token] end
 if self.tracks and self.tracks[region] then self:Stop(region,true) end
 if self.jobs[region] and self.jobs[region]~=AlphaStep or self.stops[region] then self:Stop(region,true) end
 local from=initial or region:GetAlpha()
 if not duration or duration<=0 or UI:IsReducedMotion() or from==target or UI:IsHiding() or region.IsVisible and not region:IsVisible() then
  if self.jobs[region] then self:Stop(region,true) end
  region:SetAlpha(target)
  if finished then finished() end
  return
 end
 if initial~=nil then region:SetAlpha(from) end
 self.alphas[region]=target
 self.alphaFinishes[region]=finished
 if UI.options.nativeMotion~=false and not self.jobs[region] and region.CreateAnimationGroup and
  Native(region,"_lycheeFade",client:Track(region,"_lycheeFade","Alpha"),"fade",duration,from,target,nil,nil,token) then return end
 local s=tweens[region]
 if not s then s={};tweens[region]=s end
 s.elapsed,s.from,s.duration=0,from,duration
 if UI._tokenLive then s.token=token end
 self:Start(region,AlphaStep)
end
function M:Color(panel,target,duration)
 local token=type(duration)=="string" and duration
 if token then duration=T[token] end
 local animate=duration and duration>0 and not UI:IsReducedMotion()
 if animate and self.colors[panel]==target then return end
 if self.jobs[panel]~=ColorStep or not animate or self.stops[panel] then self:Stop(panel,true) end
 if not animate then panel:SetColor(target);return end
 local from=panel.color
 local r,g,b,a
 if from then r,g,b,a=from[1],from[2],from[3],from[4]
 else
  local texture=panel._lycheeTexture or panel
  if texture.GetVertexColor then r,g,b,a=texture:GetVertexColor() end
 end
 if not r or from==target then
  if self.jobs[panel] then self:Stop(panel,true) end
  panel:SetColor(target);return
 end
 local s=tweens[panel]
 if not s then s={};tweens[panel]=s end
 if not s.value or s.value==target then s.value={} end
 s.elapsed,s.duration,s.r,s.g,s.b,s.a=0,duration,r,g,b,a or 1
 if UI._tokenLive then s.token=token end
 self.colors[panel]=target
 self:Start(panel,ColorStep)
end
-- 选择反馈:100ms 局部过渡;取消后彻底隐藏,不留半透明残影。
function M:Selection(region,selected,duration)
 local token=duration==nil and "selectionDuration" or type(duration)=="string" and duration
 duration=token and T[token] or duration or T.selectionDuration
 local animate=duration>0 and not UI:IsReducedMotion()
 if region._selMotion==selected and animate then return end
 local shown=region:IsShown()
 if not selected and not shown and not self.jobs[region] and region:GetAlpha()==0 then
  region._selMotion=false
  return
 end
 local from=shown and region:GetAlpha() or 0
 if selected and region._selMotion==nil then from=0 end
 region._selMotion=selected
 self:Stop(region,true)
 local target=selected and 1 or 0
 if selected and not shown then region:Show() end
 if not animate or from==target then PlaceSelection(region,target);return end
 local state=self.selections[region]
 if not state then state={};self.selections[region]=state end
 if UI._tokenLive then state.token=token end
 state.from,state.elapsed,state.duration,state.target=from,0,duration,target
 PlaceSelection(region,from)
 self.alphas[region]=state.target
 self:Start(region,SelectionStep)
end
-- 主窗轨迹:420ms、终点下方 64 进入;前 100ms 完成透明渐入;关闭精确倒放,中途反向从当前相位连续继续。
function M:CapturePosition()
 self.anchorPoint,self.anchorRelative,self.anchorRelativePoint,self.originX,self.originY=UI.frame:GetPoint()
 self.lastX,self.lastY=nil,nil
end
function M:SetPresence(p)
 local frame=UI.frame
  self.phase=p
  local pixelScale=frame:GetEffectiveScale()
  local offset=math.floor(-T.presenceOffset*(1-curve(p))*pixelScale+.5)/pixelScale
  local x,y=self.originX or 0,(self.originY or 0)+offset
  local u=T.presenceFadeDuration==0 and (p>0 and 1 or 0) or math.min(1,p*T.presenceDuration/T.presenceFadeDuration)
  -- Zero slope at both ends keeps the final visible frame close to transparent.
  local alpha=u*u*(3-2*u)
  if self.lastX~=x or self.lastY~=y then
   frame:SetPoint(self.anchorPoint or "CENTER",self.anchorRelative or UI.parent,self.anchorRelativePoint or "CENTER",x,y)
   self.lastX,self.lastY=x,y
  end
  if self.lastAlpha~=alpha then frame:SetAlpha(alpha);self.lastAlpha=alpha end
end
function M:StopPresence() self:Stop(presenceKey) end
function M:Presence(shown,finished)
 local target=shown and 1 or 0
 local phase=self.phase or 0
 self:StopPresence()
 self.presenceTarget,self.presenceFinished=shown,finished
 self:SetPresence(phase)
 if UI:IsReducedMotion() or T.presenceDuration==0 or phase==target then self:SetPresence(target);self.presenceFinished=nil;if finished then finished() end;return end
 local direction=shown and 1 or -1
 self:Start(presenceKey,function(dt)
  phase=T.presenceDuration==0 and target or math.max(0,math.min(1,phase+direction*dt/T.presenceDuration));self:SetPresence(phase)
  if phase==target then self.presenceFinished=nil;if finished then finished() end;return true end
 end)
end
-- 开关滑块:180ms 位置反馈;终值入册供 StopAll 落位。
function M:Switch(region,from,to)
 from=region._slideX or from
 self:Stop(region)
 if UI:IsReducedMotion() or T.switchDuration==0 then
  self.switches[region]=nil
  region:ClearAllPoints();region:SetPoint("LEFT",region:GetParent(),"LEFT",to,0);region._slideX=to
  return
 end
 local elapsed,placed=0,false
 self.switches[region]=to
 self:Start(region,function(dt)
  elapsed=T.switchDuration==0 and 1 or math.min(1,elapsed+dt/T.switchDuration)
  region._slideX=from+(to-from)*curve(elapsed)
  if not placed then region:ClearAllPoints();placed=true end
  region:SetPoint("LEFT",region:GetParent(),"LEFT",region._slideX,0)
  if elapsed==1 then self.switches[region]=nil;return true end
 end)
end
-- 停止全部活动动画,并把进行中的滑块与透明度直接置于终态。
function M:UpdateTokens(changed)
 local finish
 if self.tracks then
  for region,plan in pairs(self.tracks) do
   if changed[plan.token] then
    local duration=T[plan.token]
    if duration>0 then client:Rate(plan,plan.group,plan.baseDuration/duration)
    elseif plan.kind=="fade" or plan.kind=="reveal" then finish=finish or {};finish[region]=plan end
   end
   if plan.kind=="busy" and changed.busyAlpha then
    local low=T.busyAlpha;local mid=(1+low)*.5
    plan[1]:SetFromAlpha(mid);plan[2]:SetToAlpha(low);plan[3]:SetFromAlpha(low);plan[3]:SetToAlpha(mid)
   elseif plan.kind=="waiting" then
    if changed.waitingAlpha then plan[3]:SetFromAlpha(T.waitingAlpha) end
    if changed.waitingWidth or changed.waitingHeight or changed.waitingOffset then
     local state=self.waiting[region]
     local point=state.point[1]
     local dx=(point:find("LEFT") and 1 or point:find("RIGHT") and -1 or 0)*state.width*T.waitingWidth*.5
     local dy=(point:find("TOP") and 1 or point:find("BOTTOM") and -1 or 0)*state.height*T.waitingHeight*.5+T.waitingOffset
     plan[1]:SetScaleTo(1+T.waitingWidth,1-T.waitingHeight);plan[2]:SetOffset(dx,dy)
    end
   end
  end
 end
 if finish then for region,plan in pairs(finish) do if self.tracks[region]==plan then self:_FinishTrack(region) end end end
 for region,job in pairs(self.jobs) do
  local state=(job==AlphaStep or job==ColorStep) and tweens[region] or job==SelectionStep and self.selections[region] or job==RevealStep and self.reveals[region]
  if state and changed[state.token] then
   local duration=T[state.token]
   state.elapsed=state.duration>0 and state.elapsed*duration/state.duration or 0
   state.duration=duration
  end
 end
end
function M:StopAll(keepPersistent)
 if self.tracks then
  for region,plan in pairs(self.tracks) do
   if not keepPersistent or (plan.kind=="fade" or plan.kind=="reveal") and not self.alphaFinishes[region] then self:_FinishTrack(region,true) end
  end
 end
 if not self.driver and not next(self.busy) and not next(self.waiting) then return end
 local callbacks
 for texture in pairs(self.spins) do if not keepPersistent then texture:SetRotation(0);self.spins[texture]=nil end end
 if not keepPersistent then
  for region,saved in pairs(self.waiting) do RestoreWaiting(region,saved);self.waiting[region]=nil end
  for region,alpha in pairs(self.busy) do region:SetAlpha(alpha);self.busy[region]=nil end
 end
 for region,target in pairs(self.placements) do PlaceReveal(target,region,target[4],target[5],1);target[2]=nil;self.placements[region]=nil end
 for key,job in pairs(self.jobs) do
  if job==RectStep then PlaceRect(key,key.region,key.toX,key.toY,key.toWidth,key.toHeight);key.region=nil end
 end
 for region,job in pairs(self.jobs) do if job==SelectionStep then PlaceSelection(region,self.selections[region].target) end end
 for key in pairs(self.jobs) do
  if not keepPersistent or not (key==presenceKey or self.spins[key] or self.waiting[key] or self.busy[key] or self.alphaFinishes[key]) then
   local onStop=self.stops[key]
   if onStop then callbacks=callbacks or {};callbacks[#callbacks+1]=onStop end
   self.jobs[key]=nil;self.jobIds[key]=nil;self.startTimes[key]=nil;self.stops[key]=nil
  end
 end
 if not keepPersistent then self.presenceFinished=nil end
 if self.running and not next(self.jobs) then self.running=false;self.driver:SetScript("OnUpdate",nil);self.driver:Hide() end
 for region,to in pairs(self.switches) do
  region:ClearAllPoints();region:SetPoint("LEFT",region:GetParent(),"LEFT",to,0);region._slideX=to
 end
 for region,target in pairs(self.alphas) do if not keepPersistent or not self.alphaFinishes[region] then region:SetAlpha(target) end end
 for panel,target in pairs(self.colors) do panel:SetColor(target) end
 for region in pairs(self.switches) do self.switches[region]=nil end
 for region in pairs(self.alphas) do if not keepPersistent or not self.alphaFinishes[region] then self.alphas[region]=nil end end
 if not keepPersistent then for region in pairs(self.alphaFinishes) do self.alphaFinishes[region]=nil end end
 for panel in pairs(self.colors) do self.colors[panel]=nil end
 -- Detach and settle this batch before callbacks. A callback may start new
 -- work or re-enter StopAll without losing or repeating an old cleanup.
 if callbacks then
  local failed,message=false,nil
  for index=1,#callbacks do
   local callback=callbacks[index];callbacks[index]=nil
   local ok,err=pcall(callback)
   if not ok and not failed then failed,message=true,err end
  end
  if failed then error(message,0) end
 end
end

return M
end
