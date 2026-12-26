-- Run in a fresh Lua 5.1 process, optionally against an extracted build.
local S=dofile("tests/stubs.lua");S.Install()
local dir=(arg[1] or ".").."/"
local xml=assert(io.open(dir.."embeds.xml"))
local ns={}
for file in xml:read("*a"):gmatch('<Script file="([^"]+)"') do
 assert(loadfile(dir..file))("LibraryTest",ns)
end
xml:close()
local L=ns.LycheeUI
local ui=L:CreateContext({liveColors=true})
local C,T=ui.C,ui.Theme
local parent=CreateFrame("Frame",nil,UIParent);parent:SetSize(480,300)
local N=dofile("tests/fixtures/animation.lua")(S)
local slot=C.ActionSlot(parent,{size=40})
local noChange={preset="orbit"}
assert(not ui._glowStore)
local h=C.Glow(slot,noChange)
local layer=h.layer
assert(h.backend=="book" and layer.used==1 and h:IsPlaying())
assert(layer.running[1].FlipBookFrames==32 and layer.running[1].FlipBookRows==4)
assert(layer.running[1].target==layer.parts[1])
local count=#S.nodes
for i=1,2000 do assert(C.Glow(slot,noChange)==h and not h:Update(noChange)) end
assert(layer.running.plays==1 and #S.nodes==count)
ui:SetColors({primary={.01,.8,.3,1}})
assert(layer.parts[1].vertex[1]==ui.Theme.glowColor[1] and layer.running.plays==1)
for _,preset in ipairs({"ant","pixel","autocast"}) do
 assert(h:Update({preset=preset}))
 assert(h.backend=="book" and layer.used==1)
 assert(layer.running[1].FlipBookFrames==(preset=="autocast" and 32 or 16))
end
local pulse=C.Glow(slot,{key="cast",preset="proc",color="warning"})
assert(pulse.layer.running.loop=="NONE" and pulse.layer.used==3)
pulse.layer.running:Finish()
assert(not pulse:IsPlaying() and not pulse.active and not pulse.layer:IsVisible() and h:IsPlaying())
assert(pulse:Play() and not pulse:Play() and pulse:Stop() and not pulse:Stop())
pulse:Update({key="cast",preset="bloom"})
assert(pulse.layer.running.loop=="REPEAT" and pulse.layer.running.scripts.OnFinished==nil)
assert(pulse.layer.watch and pulse.layer:GetScript("OnSizeChanged")==nil)
local running=pulse.layer.running
slot:SetSize(201,40);pulse.layer.watch:Fire("OnSizeChanged")
assert(running.plays==4 and pulse.layer.used==5)
pulse.layer.watch:Fire("OnSizeChanged")
assert(running.plays==4)
slot:SetSize(40,40)
pulse:Update({key="cast",preset="bloom",shape="circle"})
assert(pulse.layer.running[4].target==pulse.layer.spare and not pulse.layer.spare:IsVisible())
pulse:Update({key="cast",preset="bloom"})
assert(pulse.layer.running[4].target==pulse.layer.parts[3])
assert(ui:ReleaseGlows(slot)==2 and ui:ReleaseGlows(slot)==0 and not h:Play())
assert(not next(ui._glowStore.hosts) and #ui._glowStore.pool==2)
local k=C.Glow(parent,{shape="rect",preset="orbit"})
assert(k.backend=="stream" and k.layer.used==4 and #k.layer.running==4)
for i=1,4 do
 local t=k.layer.parts[i]
 assert(t.vertexCount>=4 and k.layer.running[i].target==t and k.layer.running[i].x<0)
end
k:Update({preset="halo",shape="capsule"})
assert(k.backend=="halo" and k.layer.used==3 and k.layer.parts[1].vertexCount==0)
k:Update({preset="orbit",shape="circle",intensity=.3})
assert(k.backend=="spin" and k.layer:GetAlpha()==.3)
k:Update({preset="ant",shape="ring"})
assert(k.backend=="spin" and k.layer.running[1].Radians==-math.pi/12)
k:Update({preset="pixel",shape="rect"})
assert(k.backend=="stream" and k.layer.used==4)
k:Update({preset="halo",side="inner",width=4,offset=-4,radius=6,blend="ADD"})
assert(k.backend=="halo" and k.layer.used==8 and k.layer.parts[1].blendMode=="ADD")
k:Update({preset="halo",offset=-200})
assert(k.fallback=="no-space" and k.layer.used==0)
k:Update({shape="bar",preset="halo",static=true})
assert(k.backend=="static" and k.layer.used==3)
local vertices=N.SetVertexOffset;N.SetVertexOffset=nil
k:Update({preset="orbit"})
assert(k.fallback=="no-vertices" and k.backend=="halo")
N.SetVertexOffset=vertices
for _,spec in ipairs({{key="other"},{speed=-1},{duration=0},{offset=0/0},{intensity=2},{color={2,0,0}},
 {side="no"},{preset="blur"},{shape="no"},{path={{1,1}}},{path={{0,0},{1,1},{-1,0}}},
 {edge={file=1,columns=1,rows=1,frames=2}},{mask={}},{shape="custom"}}) do
 assert(not pcall(k.Update,k,spec))
end
assert(k:IsPlaying())
ui:Hide();assert(not k:IsPlaying() and not k.layer:IsShown())
ui:Resume();assert(k:IsPlaying())
k.layer:Hide();assert(not k:IsPlaying());k.layer:Show();assert(k:IsPlaying())
local oldLayer=k.layer
assert(k:Release() and not k:Release() and not k.host and not k.ui and not k.layer)
local protected=CreateFrame("Frame",nil,UIParent)
function protected:IsProtected() return true end
assert(not pcall(C.Glow,protected))
local other=C.Glow(protected,{overlay=slot})
assert(other.layer==oldLayer and other.layer:GetParent()==slot)
assert(not pcall(other.Update,other,{overlay=parent}))
other:Release()
slot:SetGlow("proc")
local proc=slot._glow
proc.layer.running:Finish()
assert(not proc.active and not slot:SetGlow("proc"))
assert(slot:TriggerGlow() and proc:IsPlaying())
ui:ReleaseGlows(slot)
assert(slot:SetGlow("proc") and slot._glow~=proc)
slot:Release()
assert(not slot:TriggerGlow())
local fallback=L:CreateContext()
S.unavailable="FlipBook"
local test=fallback.C.Glow(slot,{preset="orbit"})
assert(test.backend=="static" and test.fallback=="no-animation" and test.layer.parts[1].texCoords[4]==.25)
S.unavailable=nil
test:Update({preset="button",speed=0})
assert(test.backend=="static" and not test:IsPlaying())
test:Update({preset="proc",static=true})
assert(not test.active and test.fallback=="no-expiry")
local function alarm(delay,callback)
 return {delay=delay,callback=callback,Cancel=function(self) self.cancelled=true end}
end
local quiet=L:CreateContext({reducedMotion=true,clientAPI={C_Timer={NewTimer=alarm}}})
local one=quiet.C.Glow(slot,{preset="proc",speed=2,duration=1})
local first=one.layer.timeout
assert(first.delay==.5 and not one:IsPlaying())
one:Release()
local two=quiet.C.Glow(slot,{preset="proc"})
first.callback()
assert(first.cancelled and two.active)
assert(one~=two and one.released and not one.host and not one.layer)
assert(not one:Trigger() and not one:Update({preset="orbit"}) and not one:Stop() and not one:Release())
assert(two.active and two.preset=="proc" and two.layer.timeout)
two.layer.timeout.callback()
assert(not two.active)
local churn=L:CreateContext({reducedMotion=true})
local recycled={}
for i=1,180 do
 recycled[i]=churn.C.Glow(slot,{key=tostring(i),preset="halo",color={1,1,0,.4},shape="bar",width=3})
end
assert(churn:ReleaseGlows(slot)==180)
assert(not pcall(churn.C.Glow,slot,{speed=-1}))
local current=churn.C.Glow(slot)
assert(current.preset=="halo" and current.shape=="auto" and current.width==nil)
assert(current.color==churn.Theme.glowColor)
local retained=0
for _,idle in ipairs(churn._glowStore.pool) do
 if idle.freeState then retained=retained+1;assert(not next(idle.freeState)) end
end
assert(retained<=100)
for i=1,180 do assert(recycled[i].released and not recycled[i]:Play()) end
for _,name in ipairs({"orbit","halo","button","ant","bloom","pixel","autocast"}) do
 current:Update({preset=name})
 local other=churn.C.Glow(slot,{key="other",preset=name})
 for _,field in ipairs({"kind","speed","duration","intensity","offset","side","level","color","shape","blend","static","once","backend"}) do
  assert(current[field]==other[field],field)
 end
 other:Release()
end
current:Release()
for i=1,#S.nodes do assert(S.nodes[i].scripts.OnUpdate==nil) end
print("Glow: native plans, standard shapes, lifecycle, reuse and fallbacks OK")
