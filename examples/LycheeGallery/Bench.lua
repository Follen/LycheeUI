local _,G=...
local root,ui,frames,handles
local presets={{preset="halo"},{preset="orbit"},{preset="bloom"},{preset="ant"},{preset="pixel"}}
function G.BeginStress(context)
 if root then return end
 ui=context or (G.LycheeUI or _G.LycheeUI2):CreateContext({addon="LycheeGallery"})
 frames,handles={},{}
 root=CreateFrame("Frame",nil,UIParent)
 root:SetSize(700,700)
 root:SetFrameStrata("TOOLTIP")
 root:SetPoint("CENTER")
 if G.screen then
  G.screen:Hide()
  local back=root:CreateTexture(nil,"BACKGROUND")
  back:SetAllPoints(UIParent);back:SetColorTexture(.05,.05,.06,1)
 end
 for i=1,100 do
  local f=CreateFrame("Frame",nil,root)
  f:SetSize(40,40);f:SetPoint("TOPLEFT",root,"TOPLEFT",15+(i-1)%10*70,-15-math.floor((i-1)/10)*70)
  frames[i]=f
 end
end
function G.Stress(action,count,step)
 if action=="show" then root:Show();return end
 if action=="hide" then root:Hide();return end
 if action=="release" then
  for i=#handles,1,-1 do handles[i]:Release();handles[i]=nil end
  return
 end
 local glow=ui.C.Glow
 for i=1,count do
  local option=presets[(i-1+(step or 0))%#presets+1]
  if action=="mount" then handles[i]=glow(frames[i],option)
  elseif action=="update" then handles[i]:Update(option)
  elseif action=="stop" then handles[i]:Stop()
  elseif action=="play" then handles[i]:Play()
  else error("unknown test step") end
 end
end
function G.StressStats()
 local playing,driver,textures,groups,channels,watch=0,0,0,0,0,0
 for i=1,#handles do
  local h=handles[i]
  local layer=h.layer
  if layer.running and layer.running:IsPlaying() then playing=playing+1 end
  if layer:GetScript("OnUpdate") or frames[i]:GetScript("OnUpdate") then driver=driver+1 end
  if layer.watch then watch=watch+1 end
  textures=textures+select("#",layer:GetRegions())
  for _,group in ipairs({layer:GetAnimationGroups()}) do
   groups=groups+1
   channels=channels+select("#",group:GetAnimations())
  end
 end
 return #handles,playing,driver,watch,textures,groups,channels,#(ui._glowStore and ui._glowStore.pool or {})
end
function G.EndStress()
 G.Stress("release")
 root:Hide()
 if G.screen then G.screen:Show() end
end
