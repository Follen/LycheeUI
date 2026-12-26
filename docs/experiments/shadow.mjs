import {stage,session,wait} from "../../tools/emulator.mjs"
import assert from "node:assert/strict"
import {writeFileSync} from "node:fs"
const report=[]
stage("examples/LycheeGallery",addon=>{
 for(const scale of [1,.8]) session(addon,{viewport:"960x420",scale},s=>{
  s.lua(`LycheeGallery.screen:Hide()
   local lib=LycheeUI2
   local reference=lib:CreateContext({addon="LycheeGallery",clientAPI={}})
   local native=lib:CreateContext({addon="LycheeGallery"})
   local root=CreateFrame("Frame",nil,UIParent)
   root:SetAllPoints(UIParent);root:SetFrameStrata("TOOLTIP")
   local base=root:CreateTexture(nil,"BACKGROUND")
   base:SetAllPoints();base:SetColorTexture(.25,.26,.29,1)
   local list={}
   for i,r in ipairs({12,16,24,28}) do
    local p=CreateFrame("Frame",nil,root)
    p:SetSize(156,108);p:SetPoint("TOPLEFT",44+(i-1)*234,-42)
    local a,b=reference.C.Shadow(p,r),native.C.Shadow(p,r)
    assert(#a.regions==9 and #b.regions==1 and b.sliced)
    native.C.Panel(p,"surface",r)
    list[i]={a,b,p}
   end
   function ShowCases(sliced,large)
    for i,pair in ipairs(list) do
     pair[1]:SetShown(not sliced);pair[2]:SetShown(sliced)
     pair[3]:SetSize(large and 183 or 156,large and 254 or 108)
     if large then
      pair[1]:SetAlpha(.65);pair[2]:SetAlpha(.65)
      pair[1]:SetRadius(16);pair[2]:SetRadius(16)
     end
    end
   end`)
  for (const large of [false,true]) {
   const hashes=[]
   for(const on of [false,true]){
    s.lua("ShowCases("+on+","+large+")")
    s.actions(wait(6))
    hashes.push(s.capture("dist/visuals/emulator-20103/probes/shadow-"+scale+"-"+large+"-"+on+".png"))
   }
   assert.equal(hashes[0],hashes[1])
   report.push({scale,large,manual:9,native:1,sha256:hashes[0]})
  }
  s.status()
 })
})
writeFileSync("dist/shadow.json",JSON.stringify(report,null,2)+"\n")
console.log("Matched shadow pixels in",report.length,"scenarios")
