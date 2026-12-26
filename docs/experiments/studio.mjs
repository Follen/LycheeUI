import {session,wait,move,mouse} from "../../tools/emulator.mjs"
import {buildAddon} from "../../tools/build.mjs"
import {runtimeFiles} from "../../tools/package.mjs"
import {readFileSync,writeFileSync,cpSync,mkdirSync,mkdtempSync,realpathSync,rmSync} from "node:fs"
import {tmpdir} from "node:os"
import {join,dirname} from "node:path"
import {execFileSync,spawnSync} from "node:child_process"
import assert from "node:assert/strict"
const parent=realpathSync(tmpdir()),work=mkdtempSync(join(parent,"lui-materials-"))
const {loadVersion}=JSON.parse(readFileSync(".lock"))
const source="examples/StudioKit",results={},out="dist/visuals/emulator-"+loadVersion+"/studio"
const data="docs/experiments/"+loadVersion
mkdirSync(data,{recursive:true})
const modes=["source","dynamic","auto","static"]
const clicks=(x,y)=>[move(x,y),wait(2),mouse("down",x,y),wait(2),mouse("up",x,y),wait(3)]
const run=(exe,args)=>execFileSync(exe,args,{windowsHide:true,encoding:"utf8"})
function compare(a,b) {
 const result=spawnSync(process.env.MAGICK||"magick",["compare","-metric","PAE",a,b,"null:"],{encoding:"utf8",windowsHide:true})
 if(result.error) throw result.error
 assert.ok(result.status<=1,result.stderr)
 return Math.round(+result.stderr.match(/\(([^)]+)\)/)[1]*255)
}
try {
 for(const mode of modes) {
  const dest=join(work,mode),addon=join(dest,"StudioKit")
  mkdirSync(dest)
  const report=results[mode]={frames:{}}
  if(mode==="source"){
   cpSync(source,addon,{recursive:true})
   for(const path of runtimeFiles())cpSync(path,join(addon,"Libs/LycheeUI",path))
   const toc=join(addon,"StudioKit.toc")
   writeFileSync(toc,readFileSync(toc,"utf8").replace("Materials.lua","Libs\\LycheeUI\\embeds.xml\nMaterials.lua"))
  }else{
   const path=join(dest,"addon.zip")
   const info=buildAddon(source,{mode,strict:true,out:path})
   report.zipBytes=info.zipBytes;report.materials=info.materials
   run("tar",["-xf",path,"-C",dest])
  }
  if (!process.argv.includes("--bench-only")) session(addon,{viewport:"780x490"},s=>{
   s.lua(`function StudioState()
    local f=StudioKitPreview
    local _,_,_,button=f.ui:GetMaterial(f.action,"surface")
    local _,_,_,fill=f.ui:GetMaterial(f.bar,"fill")
    for _,row in ipairs(f.rows.rows) do
     local _,_,_,selected=f.ui:GetMaterial(row,"selected")
     assert(selected==(row.key==1 and "grain" or "satin"),"skin leaked to another row")
    end
    assert(f.ui:GetToken("primary")[1]==(f.key==1 and .84 or f.key==2 and .08 or .86))
    return f.key.."/"..button.."/"..fill
   end`)
   const capture=(name,expected)=>{
    const state=s.lua("return StudioState()")
    assert.equal(state,expected,mode+" "+name+": "+state)
    const path=out+"/"+mode+"-"+name+".png"
    const hash=s.capture(path)
    const base=results.source.frames[name]
    const maxChannelDelta=!base||hash===base.hash?0:compare(out+"/source-"+name+".png",path)
    assert.ok(maxChannelDelta<=1,name+" off by "+maxChannelDelta)
    report.frames[name]={state,hash,maxChannelDelta}
   }
   s.actions(wait(8))
   capture("initial","1/silk/silk")
   s.actions(move(413,366),wait(3))
   capture("hover","1/rim/silk")
   s.actions(mouse("down",413,366),wait(3))
   capture("pressed","1/press/silk")
   s.actions(mouse("up",413,366),wait(3),move(722,352),wait(2))
   capture("theme","2/silk/silk")
   s.actions(...clicks(374,273),move(722,352),wait(2))
   capture("instance","2/silk/grain")
   s.lua("StudioKitPreview.rows:SetPixelOffset(204,false); StudioKitPreview:Choose(7)")
   s.actions(wait(4))
   capture("reuse","7/silk/grain")
   s.lua("StudioKitPreview:Hide()")
   s.actions(wait(6))
   s.lua("StudioKitPreview:Show()")
   s.actions(wait(4))
   capture("reopen","7/silk/grain")
   s.actions(...clicks(574,366),move(722,352),wait(5))
   capture("reset","1/silk/silk")
   assert.equal(report.frames.initial.hash,report.frames.reset.hash)
   s.status()
  })
  if(!process.argv.includes("--bench-only"))console.log(mode,"8 surfaces passed")
 }
 if (process.platform==="win32" && !process.argv.includes("--visual-only")) {
  const rows=["mode,round,phase,calls,elapsed_us,cpu_us,paused_KiB,retained_KiB,nodes"]
  for(let round=1;round<=5;round++)for(const mode of round%2?modes:[...modes].reverse()){
   const lines=run(process.env.LUA51||"lua",["docs/experiments/studio.lua",join(work,mode,"StudioKit")])
   for(const line of lines.trim().split(/\r?\n/))rows.push(mode+","+round+","+line)
  }
  writeFileSync(data+"/studio.csv",rows.join("\n")+"\n")
 }
 if(!process.argv.includes("--bench-only"))writeFileSync(data+"/studio.json",JSON.stringify(results,null,2)+"\n")
}finally{
 assert.equal(dirname(realpathSync(work)),parent)
 assert.equal(realpathSync(work),work)
 rmSync(work,{recursive:true})
}
