import {stage,session,wait} from "./emulator.mjs"
stage("examples/LycheeGallery",addon=>session(addon,{viewport:"1140x570"},s=>{
 const code = `local g=LycheeGallery;g.screen:Hide()
 local f=CreateFrame("Frame",nil,UIParent)
 f:SetAllPoints(UIParent)
 f:SetFrameStrata("TOOLTIP")
 local bg=f:CreateTexture(nil,"BACKGROUND")
 bg:SetAllPoints();bg:SetColorTexture(.075,.078,.087,1)
 local values={0,1,3,25,44,50,75,95,96,97,98,99,100}
 for k,v in ipairs(values) do
  for n,b in ipairs({{80,true},{79,true},{80,false},{55,true},{46,true},{25,true}}) do
   local x=10+86*(k-1)
   local r=g.C.ProgressRing(f,{size=b[1],round=b[2],value=v,max=100})
   r:SetPoint("CENTER",f,"TOPLEFT",x+40,-(n-1)*89-50)
   if n==1 then local t=g.C.Text(f,tostring(v),"caption","text");t:SetPoint("CENTER",r) end
  end
 end`
 s.lua(code)
 s.actions(wait(4))
 s.status()
 s.capture("dist/visuals/emulator-"+Number(s.lua("return LycheeUI2.version"))+"/probes/rings.png")
}))
