// Record behavior even if this capability improves in a newer emulator.
import {stage,session,wait} from "../../tools/emulator.mjs"
import {writeFileSync} from "node:fs"
const report=[]
stage("examples/LycheeGallery",addon=>session(addon,{viewport:"740x420"},s=>{
s.lua(`LycheeGallery.screen:Hide()
local ui=LycheeUI2:CreateContext({addon="LycheeGallery"})
local root=CreateFrame("Frame",nil,UIParent);root:SetAllPoints();root:SetFrameStrata("TOOLTIP")
local bg=root:CreateTexture(nil,"BACKGROUND");bg:SetAllPoints();bg:SetColorTexture(.05,.05,.06,1)
local list={}
local d=C_DurationUtil.CreateDuration()
d:SetTimeFromStart(GetTime(),3,1)
for i=1,4 do
 local f=CreateFrame("StatusBar",nil,root);f:SetPoint("TOPLEFT",22,-i*70);f:SetSize(312,32)
 local t=f:CreateTexture(nil,"ARTWORK")
 local target=t
 if i>2 then
  target=f:CreateTexture(nil,"ARTWORK")
  t:SetColorTexture(0,0,0,0)
  target:SetAllPoints(t)
 end
 target:SetTexture(ui.Theme.media.."surfaces.tga");target:SetVertexColor(.9,.28,.3)
 f:SetStatusBarTexture(t)
 f:SetReverseFill(i%2==0)
 f:SetTimerDuration(d,0,1)
 target:SetTexCoord(2/512,254/512,226/256,254/256)
 list[i]=f
end
function ReadStatus()
 local a={}
 for i,f in ipairs(list) do
 local t=f:GetStatusBarTexture()
 a[i]=string.format("%.2f %.2f %.2f %.2f %.2f",f:GetValue(),t:GetWidth(),t:GetLeft(),t:GetRight(),t:GetHeight())
 end
 return d:GetRemainingDuration(),table.concat(a," / ")
end`)
for(let n of [1,50,90]) {s.actions(wait(n));const data=s.lua("return ReadStatus()");console.log(data);report.push({n,data,sha256:s.capture("dist/visuals/emulator-20103/probes/native-bar-"+n+".png")})}
s.status()
}))
writeFileSync("dist/statusbar.json",JSON.stringify(report,null,2)+"\n")
