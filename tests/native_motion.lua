local S=dofile("tests/stubs.lua");S.Install()
local ns={};dofile("tests/load.lua")("Live",ns)
local L=ns.LycheeUI
local ui=L:CreateContext({liveColors=true,reducedMotion=false})
local C,T=ui.C,ui.Theme
local host=CreateFrame("Frame",nil,UIParent);host:SetSize(440,300)
dofile("tests/fixtures/animation.lua")(S)
local M=ui.Motion
local spin,wait,busy,fade,move=host:CreateTexture(),host:CreateTexture(),host:CreateTexture(),host:CreateTexture(),host:CreateTexture()
wait:SetSize(20,40);wait:SetPoint("TOP",host,"TOP",0,1);busy:SetAlpha(.4)
local calls=0
M:Spin(spin,true);M:Waiting(wait,true);M:Busy(busy,true)
M:Alpha(fade,.2,1,1,function() calls=calls+1 end)
M:Reveal(move,"CENTER",host,"CENTER",30,0,-20,0,1)
assert(M:Count()==5 and not M.running and not M.driver and M:IsRunning(move))
assert(M.tracks[spin].group.loop=="REPEAT" and M.tracks[wait].group.loop=="BOUNCE")
assert(M.tracks[busy][3].Order==3 and M.tracks[busy][1].FromAlpha==(1+T.busyAlpha)/2)
local n=#S.groups
M.tracks[fade].group.progress=.5;M:Alpha(fade,1,1,nil,function() calls=calls+5 end)
assert(math.abs(M.tracks[fade].from-.4)<.0001)
M.tracks[fade].group:Finish()
assert(calls==5 and fade:GetAlpha()==1 and not M:IsRunning(fade))
M.tracks[move].group.progress=.5;M:Reveal(move,"CENTER",host,"CENTER",50,0,0,0,1)
assert(M.placements[move].fromX==25)
M:FinishPlacement(move);assert(select(4,move:GetPoint())==50 and not M:IsRunning(move))
M:StopAll(true);assert(M:Count()==3)
host:Hide()
assert(M:Count()==0 and busy:GetAlpha()==.4 and wait:GetHeight()==40)
local hidden=host:CreateTexture()
M:Alpha(hidden,.4,1,1,function() calls=calls+1 end)
assert(calls==6 and hidden:GetAlpha()==.4 and M:Count()==0)
M:Reveal(hidden,"CENTER",host,"CENTER",14,3,-10,2,1)
assert(M:Count()==0 and select(4,hidden:GetPoint())==14 and #S.groups==n)
host:Show()
for i=1,30 do M:Spin(spin,true);M:Waiting(wait,true);M:Busy(busy,true);M:StopAll() end
assert(#S.groups==n and M:Count()==0)
for _,g in ipairs(S.groups) do assert(not g.playing) end
ui.options.reducedMotion=true;M:Busy(busy,true);M:Waiting(wait,true);M:Spin(spin,true)
assert(M:Count()==0);M:StopAll()
ui.options.reducedMotion=false
S.unavailable="Rotation"
local fallback=host:CreateTexture()
M:Spin(fallback,true);M:Tick(.2);assert(M.running and fallback.rotation~=0)
host:Hide();assert(M:Count()==0 and not M.driver:GetScript("OnUpdate"))
print("Native tracks, interruption, reuse, lifecycle and motion fallback passed")
