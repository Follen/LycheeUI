// Compare actual dispatched pointer input. This intentionally evaluates a candidate
// that may fail visual parity, so record mismatches rather than hiding them.
import {stage,session,wait,move,mouse} from "../../tools/emulator.mjs"
import {writeFileSync} from "node:fs"
const results={}
stage("examples/LycheeGallery",addon=>{
 for(const native of [false,true]) session(addon,{viewport:"560x270"},s=>{
  s.lua(`LycheeGallery.screen:Hide()
   local u=LycheeUI2:CreateContext({addon="LycheeGallery",reducedMotion=true})
   local root=CreateFrame("Frame",nil,UIParent)
   root:SetAllPoints();root:SetFrameStrata("TOOLTIP")
   local base=root:CreateTexture(nil,"BACKGROUND");base:SetAllPoints()
   base:SetColorTexture(.07,.08,.09,1)
   local b=u.C.Button(root,"Button 2.0",160)
   control=b
   b:SetPoint("TOPLEFT",80,-70)
   if ${native} then
    -- Keep the label, normal panel and disabled group alpha identical.
    b:SetScript("OnEnter",nil);b:SetScript("OnLeave",nil)
    b:SetScript("OnMouseDown",nil);b:SetScript("OnMouseUp",nil)
    local function build(color)
     local layer=u.C._Pill(b,color,"buttonRadius")
     assert(#layer.regions==1)
     return layer.regions[1]
    end
    b:SetHighlightTexture(build("rowHover"),"BLEND")
    b:SetPushedTexture(build("pressed"))
    b:SetDisabledTexture(build("control"))
   end`)
  function shot(name,...actions){
   s.actions(...actions,wait(15))
   const pair=results[name]??={}
   pair[native?"native":"library"]=s.capture(`dist/visuals/emulator-20103/probes/button-${native}-${name}.png`)
   if(native) pair.equal=pair.library===pair.native
  }
  shot("rest",move(10,10))
  shot("hover",move(160,90))
  shot("press",mouse("down",160,90))
  shot("drag-off",move(10,10))
  shot("cancel",mouse("up",10,10))
  s.lua("control:SetAvailable(false)")
  shot("disabled",move(160,90))
  s.status()
 })
})
writeFileSync("dist/buttons.json",JSON.stringify(results,null,2)+"\n")
console.log(Object.entries(results).map(([k,v])=>k+" "+v.equal))
