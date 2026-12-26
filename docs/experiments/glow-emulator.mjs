import {stage,session,wait} from "../../tools/emulator.mjs"
import {writeFileSync} from "node:fs"
import {execFileSync} from "node:child_process"
import {performance} from "node:perf_hooks"
import assert from "node:assert/strict"
const counts=[0,1,40,100]
const csv=["n,phase,round,frames,cpu_ms,wall_ms,handles,playing,on_update,watchers,textures,groups,animations,pool"]
const rounds=Number(process.argv[2]||3)
const frames=Number(process.argv[3]||600)
const out="docs/experiments/glow-emulator.csv"
stage("examples/LycheeGallery",addon=>session(addon,{},s=>{
 const cpu=()=>Number(execFileSync("pwsh",["-NoProfile","-NonInteractive","-Command",
  "(Get-Process -Id "+Number(s.result.pid)+").TotalProcessorTime.Ticks"],{encoding:"utf8",windowsHide:true}))/10000
 function run(n,phase,round,code,expected){
  const before=cpu(),start=performance.now()
  if(code) s.lua("local g=LycheeGallery;"+code)
  else s.actions(wait(frames))
  const wall=performance.now()-start
  const elapsed=cpu()-before
  const stats=s.lua("return LycheeGallery.StressStats()").trim().split(/\s+/).map(Number)
  assert.equal(stats.length,8)
  assert.equal(stats[1],expected,phase+" play")
  assert.equal(stats[2],0,phase+" update")
  csv.push([n,phase,round,code?0:frames,elapsed.toFixed(3),wall.toFixed(3),...stats].join(","))
  return stats
 }
 for(let round=1;round<=rounds;round++){
  for(const n of round%2?counts:[...counts].reverse()){
   s.reload()
   s.lua("LycheeGallery.BeginStress()")
   const warm=run(n,"mount",round,'g.Stress("mount",'+n+')',n)
   s.actions(wait(12))
   run(n,"play",round,null,n)
   run(n,"unchanged",round,'for i=1,100 do g.Stress("update",'+n+') end',n)
   const changed=run(n,"switch",round,'g.Stress("update",'+n+',1)',n)
   run(n,"hide",round,'g.Stress("hide")',0)
   run(n,"hidden",round,null,0)
   run(n,"resume",round,'g.Stress("show")',n)
   const free=run(n,"release",round,'g.Stress("release")',0)
   assert.equal(free.at(-1),n)
   const again=run(n,"rebind",round,'g.Stress("mount",'+n+',1)',n)
   assert.deepEqual(again,changed)
   assert.equal(s.status().lua_error_count,0)
   console.log(round,n,warm.join("/"))
   writeFileSync(out,csv.join("\n")+"\n")
  }
 }
}))
