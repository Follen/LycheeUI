local addon,G=...
local C,ui,L,at,card,label,hint=G.C,G.ui,G.locale,G.at,G.card,G.label,G.hint

local entries={
 {4.8,L("准备","Ready"),135812,"A"},
 {10.3,L("第一轮","First wave"),135846,"B"},
 {15.9,L("集合","Gather"),136116,"A"},
 {15.9,L("转移","Move"),136048,"B"},
 {23.8,L("休整","Break"),135857,"A"},
 {29.4,L("结束","Finish"),135735,"B"}
}
local function Controls(p,r,set)
 local function load(timers)
  timers:Clear()
  local now=ui.Client:Now()
  for i,d in ipairs(entries) do
   timers:Start(i,{finish=now+d[1],duration=30,icon=d[3],name=d[2],group=d[4]})
  end
 end
 r.timers=set
 local function update(timers,method)
  for i=1,#entries do method(timers,i) end
 end
 local function start() set:Batch(load) end
 local function pause() set:Batch(update,set.Pause) end
 local function resume() set:Batch(update,set.Resume) end
 local function stop() set:Clear() end
 local function sync() set:Sync(2,3) end
 local items={{"start",L("重新开始","Restart"),start},{"pause",L("暂停","Pause"),pause},
  {"resume",L("继续","Resume"),resume},{"sync",L("校时","Sync"),sync},{"stop",L("停止","Stop"),stop}}
 for i,v in ipairs(items) do
  r[v[1]]=at(C.Button(p,v[2],166,v[3]),(i-1)*183,638)
 end
 start()
end
G.Register("timers",L("倒计时","Timers"),"timer",function(p,r)
 local set=ui:CreateTimerSet()
 local a=card(p,0,0,440,365,L("倒计时列表","Timer stack"))
 r.stack=at(C.TimerStack(a,{timers=set,width=400,capacity=6}),20,57)
 hint(a,L("按剩余时间排序，最后五秒高亮","Sorted by time left. Highlighted in the last 5 s."),20,330,400)
 local b=card(p,456,0,442,365,L("独立条形计时器","Individual timers"))
 r.bar=at(C.TimerBar(b,{width=402,timers=set,id=2,precision=1}),20,73)
 r.reverse=at(C.TimerBar(b,{width=402,timers=set,id=4,reverse=true}),20,123)
 r.up=at(C.TimerBar(b,{timers=set,id=6,vertical=true}),20,183)
 r.down=at(C.TimerBar(b,{timers=set,id=5,vertical=true,reverse=true}),120,183)
 hint(b,L("从下向上","Bottom to top"),240,242,178)
 hint(b,L("从上向下","Top to bottom"),240,276,178)
 local d=card(p,0,381,898,236,L("圆环、图标与冷却遮罩","Rings, icons and cooldown overlays"))
 r.ring=at(C.TimerRing(d,{timers=set,id=2,precision=1}),20,91)
 r.other=at(C.TimerRing(d,{timers=set,id=6,size=112}),136,75)
 r.icon=at(C.TimerIcon(d,{timers=set,id=1}),326,107)
 r.next=at(C.TimerIcon(d,{timers=set,id=3}),396,107)
 local host=G.frame(d,540,94,72,72)
 C.ActionSlot(host,{size=72,file=135846}):SetPoint("CENTER")
 r.overlay=C.CooldownOverlay(host,{timers=set,id=2})
 hint(d,L("原生冷却层","Native cooldown"),646,103,225)
 hint(d,L("暂停时保留进度","Keeps progress on pause"),646,134,225)
 Controls(p,r,set)
end)

G.Register("events",L("事件时间轴","Timelines"),"clock",function(p,r)
 local set=ui:CreateTimerSet()
 local a=card(p,0,0,898,242,L("水平时间轴","Horizontal timeline"))
 r.axis=at(C.EventTimeline(a,{timers=set,width=858,height=150,lanes=3,itemSize=156}),20,68)
 local b=card(p,0,258,440,359,L("垂直时间轴","Vertical timeline"))
 r.vertical=at(C.EventTimeline(b,{timers=set,width=400,height=272,vertical=true}),20,65)
 local c=card(p,456,258,442,359,L("反向与避让","Reverse with lanes"))
 r.inverted=at(C.EventTimeline(c,{timers=set,width=402,height=272,vertical=true,reverse=true}),20,65)
 Controls(p,r,set)
end)
