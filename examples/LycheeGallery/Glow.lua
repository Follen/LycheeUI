local addon,G=...
local C,ui,L,at,card,label,hint=G.C,G.ui,G.locale,G.at,G.card,G.label,G.hint
G.Register("glow",L("轮廓与发光","Glow"),"zap",function(p,r)
 local all={}
 r.effects=all
 local function mount(frame,o)
  local glow=C.Glow(frame,o)
  all[#all+1]=glow
  return glow
 end
 local function plate(parent,y,height)
  local bed=G.frame(parent,0,y,parent:GetWidth(),height)
  bed:SetFrameLevel(parent:GetFrameLevel())
  return bed
 end
 local presets={"halo","orbit","bloom"}
 local titles={L("柔光","Halo"),L("追光","Orbit"),L("绽放","Bloom")}
 local usages={L("持续生效","Active"),L("正在引导","Channeling"),L("冷却结束","Cooldown complete")}
 local actions={L("开启提醒","Enable alerts"),L("加入队列","Join queue"),L("立即使用","Use now")}
 local icons={135812,135846,136048}
 for i,mode in ipairs(presets) do
  local a=card(p,(i-1)*304,0,290,301,titles[i])
  hint(a,usages[i],20,49,250)
  local area=plate(a,78,204)
  local first=at(C.ActionSlot(area,{size=52,file=icons[i]}),54,24)
  local second=at(C.ActionSlot(area,{size=52,radius=26,file=136116}),184,24)
  mount(first,{preset=mode})
  mount(second,{preset=mode,shape="circle"})
  local b=at(C.Button(area,actions[i],218,function() all[3*i]:Trigger() end),36,121)
  mount(b,{preset=mode,shape="capsule"})
 end
 local b=card(p,0,317,550,284,L("动作栏与读条","Action bar and cast"))
 local slots=plate(b,56,89)
 local files={136048,135846,135857,135812,136116,132222,135735,132089}
 for i,file in ipairs(files) do
  local f=at(C.ActionSlot(slots,{file=file,size=46}),24+(i-1)*65,21)
  if i==4 then mount(f,{preset="orbit"}) end
  if i==2 or i==6 then f:SetDisabled(true) end
 end
 label(b,L("正在施放","Casting"),24,165,270,"label","muted")
 local stamp=label(b,"1.8 s",410,165,115,"label");stamp:SetJustifyH("RIGHT")
 local track=plate(b,197,66)
 local long=at(C.Meter(track,{width=502,height=16,value=63,total=100}),24,25)
 mount(long,{preset="orbit",shape="capsule"})
 local c=card(p,566,317,332,284,L("图标提示","Icon effects"))
 local samples=plate(c,59,92)
 local effects={"ant","pixel","button","autocast","proc"}
 for i,mode in ipairs(effects) do
  local x=21+(i-1)*60
  local f=at(C.ActionSlot(samples,{file=135812}),x,26)
  local effect=mount(f,{preset=mode})
  local caption=hint(c,mode,x-11,158,62)
  caption:SetJustifyH("CENTER")
  if mode=="proc" then r.proc=effect end
 end
 r.flash=at(C.Button(c,L("单次触发","Trigger once"),292,function() r.proc:Trigger() end),20,216)
 local function play() for _,g in ipairs(all) do g:Trigger() end end
 local function stop() for _,g in ipairs(all) do g:Stop() end end
 r.play=at(C.Button(p,L("重新播放","Replay"),286,play),0,628)
 r.stop=at(C.Button(p,L("全部停止","Stop all"),286,stop),306,628)
 r.backdrop=at(C.Button(p,L("切换场景","Scene"),286,function() G.SetScene(not G.scenic) end),612,628)
 function r.Summary()
  local parts={}
  for i,g in ipairs(all) do parts[i]=(g.active and g.backend or "off")..(g.fallback and "("..g.fallback..")" or "").."/"..g.layer.used end
  return table.concat(parts," ")
 end
end)
