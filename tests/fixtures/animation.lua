return function(S)
 local N=getmetatable(UIParent)
 local Group,Anim={},{}
 Group.__index,Anim.__index=Group,Anim
 S.groups,S.channels={},{}
 function N:CreateAnimationGroup()
  local g=setmetatable({parent=self,scripts={},playing=false,plays=0},Group)
  S.groups[#S.groups+1]=g
  return g
 end
 function N:ClearVertexOffsets() self.vertexCount=0 end
 function N:SetVertexOffset(i,x,y)
  assert(i>=1 and i<=4 and x==x and y==y)
  self.vertexCount=(self.vertexCount or 0)+1
 end
 function N:RemoveMaskTexture(mask) assert(self.mask==mask);self.mask=nil end
 function Group:CreateAnimation(kind)
  if S.unavailable==kind then error(kind) end
  local a=setmetatable({kind=kind},Anim)
  self[#self+1]=a;S.channels[#S.channels+1]=a
  return a
 end
 function Group:SetLooping(mode) self.loop=mode end
 function Group:GetParent() return self.parent end
 function Group:GetProgress() return self.progress or 0 end
 function Group:SetSpeedMultiplier(value) self.speed=value end
 function Group:SetScript(event,fn) self.scripts[event]=fn end
 function Group:Play()
  assert(not self.playing)
  self.playing=true;self.plays=self.plays+1
 end
 function Group:Stop() self.playing=false end
 function Group:IsPlaying() return self.playing end
 function Group:Finish()
  self.playing=false
  if self.scripts.OnFinished then self.scripts.OnFinished(self) end
 end
 function Anim:SetTarget(t) self.target=t end
 function Anim:SetOffset(x,y) self.x,self.y=x,y end
 function Anim:SetScaleFrom(x,y) self.x1,self.y1=x,y end
 function Anim:SetScaleTo(x,y) self.x2,self.y2=x,y end
 for _,name in ipairs({"Order","FromAlpha","ToAlpha","Smoothing","Duration","EndDelay","Radians",
   "FlipBookColumns","FlipBookRows","FlipBookFrames"}) do
  local key=name
  Anim["Set"..name]=function(self,value) self[key]=value end
 end
 return N
end
