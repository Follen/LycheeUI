import {stage,session,wait} from "../../tools/emulator.mjs"
import {join} from "node:path"
import {mkdirSync,readFileSync,writeFileSync} from "node:fs"
import assert from "node:assert/strict"
const {loadVersion}=JSON.parse(readFileSync(".lock"))
const prefix="dist/visuals/emulator-"+loadVersion+"/materials/"
const record={}
const images={rail:"rails",arc:"arcs",mask:"mask-50",border:"borders",glow:"glow",shadow:"shadow-16",
 orbit:"glow-loop",ant:"glow-ant",pixel:"glow-pixel",wheel:"color-wheel",controls:"color-controls"}
stage("examples/LycheeGallery",addon=>{
 const path=join(addon,"Shell.lua")
 writeFileSync(path,readFileSync(path,"utf8").replace("addon=addon,","addon=addon,liveTokens=true,liveMaterials=true,"))
 session(addon,{},s=>{
  const lua=code=>String(s.lua("local g=LycheeGallery;local ui=g.ui;local C=ui.C;"+code)||"").trim()
  const pages=lua("local t={};for i,p in ipairs(g.pages)do t[i]=p.id end;return table.concat(t,',')").split(',')
  assert.equal(pages.length,14)
  lua(`
   local paths={${Object.entries(images).map(([k,v])=>k+'="'+v+'.tga"').join(',')}}
   g.probe={}
   for name,slots in pairs(g.LycheeUI:GetMaterialSchema())do
    local row={};g.probe[name]=row
    for slot,format in pairs(slots) do
     if format=="image" then row[slot]={file=130871,tint="primary"}
     else row[slot]={file=ui:GetToken("media")..assert(paths[format],format),format=format} end
    end
   end
   function g.Slots()
    local seen={}
    for host in pairs(ui._materials.hosts) do
     local skin=host._lycheeSkin
     for i=1,#skin do
      local e=skin[i]
      if e.source then seen[skin.kind.."."..e.slot]=true end
     end
    end
    local keys={}
    for key in pairs(seen)do keys[#keys+1]=key end
    table.sort(keys);return table.concat(keys,",")
   end
  `)
  for(const page of pages) {
   lua('g.Show("'+page+'")')
   s.actions(wait(18))
   const capture=stage=>s.capture(prefix+page+'-'+stage+'.png')
   const before=capture("base")
   const changed=+lua("return ui:SetMaterials(g.probe)")
   s.actions(wait(3))
   const after=capture("patch")
   assert.ok(changed>0 && before!==after,page)
   const restored=+lua("return ui:SetMaterials(false)")
   s.actions(wait(4))
   const reset=capture("reset")
   assert.equal(changed,restored,page+" part count")
   record[page]={changed,restored,before,after,reset}
   console.log(page,changed,restored,before===reset)
  }
  lua('g.Show("controls");local f=CreateFrame("Frame",nil,g.window);f:Hide();g.fixture=f;ui:BindMaterials(f,"Native",{surface=f:CreateTexture()});local b=C.ChoiceTrigger(g.window,100,function() end);b:SetPoint("CENTER");b:SetExpanded(true);g.trigger=b;C.Image(f,{round=true,file=130871});C.IconSlot(f,"find",{round=true});ui:OpenMenu(b,{{value=1,label="First"}},function() end)')
  lua('ui:SetMaterials(g.probe)')
  record.slots=lua("return g.Slots()").split(',')
  assert.ok(+lua("return ui:SetMaterials(false)")>0)
  record.missing=lua(`local req={};for k,v in pairs(g.LycheeUI:GetMaterialSchema())do for s in pairs(v)do req[#req+1]=k.."."..s end end;return table.concat(req,",")`).split(",").filter(x=>!record.slots.includes(x)).sort()
  console.log("missing",record.missing)
  record.errors=s.status().lua_error_count
  assert.deepEqual(record.missing,[])
 })
 // Moving scenes must be compared at the same tick across fresh sessions.
 session(addon,{},s=>{
   const pages=Object.keys(record).filter(k=>record[k]?.before)
   for(const page of pages) {
    s.lua('LycheeGallery.Show("'+page+'")')
    s.actions(wait(18))
    s.actions(wait(3))
    s.actions(wait(4))
    const p=record[page]
    if(p.before===p.reset) continue
    p.control=s.capture(prefix+page+"-control.png")
    assert.equal(p.control,p.reset,page+" restored at matching tick")
    console.log(page,"same tick",p.control===p.reset)
   }
   s.status()
 })
 mkdirSync("docs/experiments/"+loadVersion,{recursive:true})
 writeFileSync("docs/experiments/"+loadVersion+"/skin-coverage.json",JSON.stringify(record,null,2)+"\n")
})
