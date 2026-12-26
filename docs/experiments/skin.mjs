import {stage,session,wait} from "../../tools/emulator.mjs"
import assert from "node:assert/strict"
import {writeFileSync} from "node:fs"
const hashes=[]
stage("examples/LycheeGallery",addon=>session(addon,{viewport:"740x324"},s=>{
 s.lua(`LycheeGallery.screen:Hide()
 local ui=LycheeUI2:CreateContext({addon="LycheeGallery",liveColors=true,liveMaterials=true})
 local root=CreateFrame("Frame",nil,UIParent);root:SetAllPoints(UIParent);root:SetFrameStrata("TOOLTIP")
 local back=root:CreateTexture(nil,"BACKGROUND");back:SetAllPoints();back:SetColorTexture(.045,.05,.056,1)

 for i=1,3 do
  local w=100+i*30
  local b=ui.C.Button(root,"Shape "..i,w)
  b:SetPoint("TOPLEFT",28+(i-1)*230,-32)
  b:SetPrimary(true)
  b:SetHeight(i==1 and 36 or i==2 and 58 or 96)
  local f=CreateFrame("Frame",nil,root);f:SetPoint("TOPLEFT",28+(i-1)*230,-168);f:SetSize(w,82)
  ui.C.Panel(f,"primary",i*8)
 end
 function SetSkinTest(n)
  ui:SetMaterials(n==1 and {defaults={surface=130871}} or n==2 and {defaults={surface={file=ui.Theme.media.."mask-10.tga",slice={128,128,16,16,16,16}}}} or false)
 end`)
 for(const n of [0,1,2,3]){s.lua("SetSkinTest("+n+")");s.actions(wait(5));hashes.push(s.capture("dist/visuals/emulator-20103/probes/skin-"+n+".png"))}
 s.status()
}))
assert.equal(hashes[0],hashes[3])
assert.notEqual(hashes[1],hashes[2])
writeFileSync("docs/experiments/20103/skin.json",JSON.stringify({base:hashes[0],masked:hashes[1],slice:hashes[2],restored:hashes[3]},null,2)+"\n")
