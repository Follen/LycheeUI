import {stage,session,wait} from "../../tools/emulator.mjs"
import {writeFileSync} from "node:fs"
import assert from "node:assert/strict"
const report=[]
stage("examples/LycheeGallery",addon=>session(addon,{viewport:"600x330"},s=>{
 s.lua(`LycheeGallery.screen:Hide()
local ui=LycheeUI2:CreateContext({addon="LycheeGallery"})
local root=CreateFrame("Frame",nil,UIParent)
root:SetFrameStrata("TOOLTIP");root:SetAllPoints()
local bg=root:CreateTexture(nil,"BACKGROUND");bg:SetAllPoints();bg:SetColorTexture(.065,.065,.07,1)
local views={}
local set=ui:CreateTimerSet()
for i=1,4 do
 local vertical=i>2
 local b=ui.C.TimerBar(root,{timers=set,id=1,width=vertical and 32 or 300,height=vertical and 238 or 32,reverse=i%2==0,vertical=vertical,showTime=false,imminent=0})
 b:SetPoint("TOPLEFT",vertical and (i-3)*80+420 or 48,vertical and -38 or -48-(i-1)*60)
 views[i]=b
end
local axis=ui.C.EventTimeline(root,{timers=set,window=6,itemSize=92,lanes=1,width=342,height=74,showTime=false,imminent=0})
axis:SetPoint("TOPLEFT",34,-202)
set:Start(1,{name="Bolt",duration=4})
function TimerCheck(action)
 if action=="pause" then set:Pause(1)
 elseif action=="resume" then set:Resume(1)
 elseif action=="sync" then set:Sync(1,.3)
 elseif action=="hide" then root:Hide()
 elseif action=="show" then root:Show()
 elseif action=="release" then for i=1,4 do views[i]:Release() end;axis:Release()
 end
 local active=0
 for i=1,4 do if views[i].rows[1].trackMotion then active=active+1 end end
 if axis.rows[1].trackMotion then active=active+1 end
 local clock=ui._timerClock
 return active,tostring(clock.driving==nil),tostring(clock.wake~=nil),set:Remaining(1) or 0
end`)
 for(const [name,n,expected] of [["start",1,5],["half",119,5],["pause",30,0],["resume",3,5],["hide",12,0],["show",5,5],["sync",2,5],["expired",25,0],["release",2,0]]){
  s.lua("TimerCheck('"+name+"')")
  s.actions(wait(n))
  const [active,idle,alarm,left]=s.lua("return TimerCheck()").trim().split(/\s+/)
  console.log(name,active,idle,alarm,left)
  assert.equal(+active,expected)
  assert.equal(idle,"true")
  assert.equal(alarm,expected?"true":"false")
  const sha256=s.capture("dist/visuals/emulator-20103/probes/timer-"+name+".png")
  report.push({name,active:+active,idle,alarm,left:+left,sha256})
 }
 s.status()
}))
assert(report[2].left===report[1].left && report[4].left<report[3].left)
writeFileSync("dist/timer-native.json",JSON.stringify(report,null,2)+"\n")
