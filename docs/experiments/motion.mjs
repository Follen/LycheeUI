import {stage,session,wait} from "../../tools/emulator.mjs"
import {writeFileSync} from "node:fs"
import assert from "node:assert/strict"
const report=[]
stage("examples/LycheeGallery",addon=>session(addon,{viewport:"580x460"},s=>{
 s.lua(`LycheeGallery.screen:Hide()
local ui=LycheeUI2:CreateContext({addon="LycheeGallery"})
local root=CreateFrame("Frame",nil,UIParent)
root:SetFrameStrata("TOOLTIP");root:SetAllPoints()
local bg=root:CreateTexture(nil,"BACKGROUND");bg:SetAllPoints();bg:SetColorTexture(.065,.065,.07,1)
local M=ui.Motion
local tags={"spin","busy","waiting","fade","reveal"}
local textures={}
local calls=0
for i,k in ipairs(tags) do
 local t=root:CreateTexture()
 t:SetSize(92,18);t:SetPoint("CENTER",root,"TOPLEFT",124,-i*74)
 t:SetColorTexture(.88,.23,.32,1)
 textures[i]=t
 if i==1 then M:Spin(t,true,1)
 elseif i==2 then M:Busy(t,true)
 elseif i==3 then M:Waiting(t,true)
 elseif i==4 then M:Alpha(t,1,1,.2,function() calls=calls+1 end)
 else M:Reveal(t,"CENTER",root,"TOPLEFT",410,-i*74,-286,0,1) end
end
function ProbeMotion(op)
 if op=="close" then root:Hide()
 elseif op=="interrupt" then M:Alpha(textures[4],.1,.35);M:Reveal(textures[5],"CENTER",root,"TOPLEFT",360,-370,0,0,.35)
 elseif op=="restart" then root:Show();M:Spin(textures[1],true);M:Busy(textures[2],true);M:Waiting(textures[3],true);M:Alpha(textures[4],1,.5,.1,function() calls=calls+1 end)
 elseif op=="reduced" then ui.options.reducedMotion=true;M:StopAll();M:Busy(textures[2],true);M:Waiting(textures[3],true);M:Spin(textures[1],true) end
 local kinds={}
 for i,t in ipairs(textures) do kinds[i]=M.tracks and M.tracks[t] and M.tracks[t].kind or "-" end
 return M:Count(),tostring(not M.driver or not M.driver:GetScript("OnUpdate")),calls,table.concat(kinds,","),textures[4]:GetAlpha(),select(4,textures[5]:GetPoint())
end`)
 for (const [name,n,count,callbacks] of [["start",1,5,0],["progress",15,5,0],["interrupt",3,5,0],["end",40,3,0],["close",2,0,0],["restart",35,3,1],["reduced",3,0,1]]){
  s.lua("ProbeMotion('"+name+"')")
  s.actions(wait(n))
  const [active,idle,called,kinds,alpha,x]=s.lua("return ProbeMotion()").trim().split(/\s+/)
  assert.equal(+active,count);assert.equal(idle,"true");assert.equal(+called,callbacks)
  if(name==="end") {assert.equal(+x,360);assert(Math.abs(+alpha-.1)<1e-5)}
  const sha256=s.capture("dist/visuals/emulator-20103/probes/motion-"+name+".png")
  report.push({name,count,callbacks,kinds,alpha:+alpha,x:+x,sha256})
 }
 s.status()
}))
assert.notEqual(report[1].sha256,report[0].sha256)
writeFileSync("dist/motion.json",JSON.stringify(report,null,2)+"\n")
console.log("5 native animation tracks, interruption, completion and no Lua driver verified")
