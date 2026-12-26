import {session,wait} from '../../tools/emulator.mjs'
import {runtimeFiles} from '../../tools/package.mjs'
import {cpSync, mkdirSync, mkdtempSync, realpathSync, rmSync, writeFileSync} from 'node:fs'
import {join,dirname} from 'node:path'
import {tmpdir} from 'node:os'
import {execFileSync} from 'node:child_process'
import assert from 'node:assert/strict'
const report=['round,build,phase,frames,paints,active,heap_KiB,cpu_ms,working_KiB,peak_KiB,private_KiB,sha256']
const rounds=Number(process.argv[2]||3)
const soak=process.argv.includes('--soak')
const output=soak?'docs/experiments/20104/client-soak.csv':'docs/experiments/20104/client-mixed.csv'
const path='dist/visuals/emulator-20104/probes/mixed-'
const parent=realpathSync(tmpdir()),work=mkdtempSync(join(parent,'lychee-mixed-'))
function sample(pid){
 const ps='$p=Get-Process -Id '+Number(pid)+';$p.TotalProcessorTime.Ticks;$p.WorkingSet64;$p.PeakWorkingSet64;$p.PrivateMemorySize64'
 const nums=execFileSync('pwsh',['-NoLogo','-NoProfile','-NonInteractive','-Command',ps],{encoding:'utf8',windowsHide:true}).trim().split(/\s+/).map(Number)
 return [nums[0]/10000,...nums.slice(1).map(v=>Math.round(v/1024))]
}
try {
 for(const build of [20103,20104]){
  const base=build===20103?'dist/before-20103/LycheeUI':'.'
  const dir=join(work,String(build),'MixedTrial')
  mkdirSync(dir,{recursive:true})
  for(const p of runtimeFiles(base))cpSync(join(base,p),join(dir,'Libs/LycheeUI',p))
  cpSync('docs/experiments/client-mixed.lua',join(dir,'Main.lua'))
  writeFileSync(join(dir,'MixedTrial.toc'),'## Interface: 120107\n## Title: MixedTrial\nLibs\\LycheeUI\\embeds.xml\nMain.lua\n')
 }
 for(let r=1;r<=rounds;r++) for(const build of r%2?[20103,20104]:[20104,20103]) {
  session(join(work,String(build),'MixedTrial'),{viewport:'1160x580'},s=>{
   const pid=s.result.pid
   function phase(label,action,frames,expected){
    if(action)s.lua('ClientMixed("'+action+'")')
    const [start]=sample(pid)
    s.actions(wait(frames))
    const [stop,ws,peak,privateBytes]=sample(pid)
    const [version,n,paints,active,heap]=String(s.lua("return ClientMixed()")).trim().split(/\s+/).map(Number)
    assert.equal(version,build)
    assert.equal(n,expected,label)
    if(label==='hidden'||label==='reopen')assert.equal(active,0)
    const hash=!soak&&r===1?s.capture(path+build+'-'+label+'.png'):''
    report.push([r,build,label,n,paints,active,heap,stop-start,ws,peak,privateBytes,hash].join(','))
    console.log(r,build,label,n,stop-start,ws)
   }
   phase('idle',null,30,0)
   phase('mixed','start',3600,3600)
   phase('repeat',null,7200,10800)
   const cycles=soak?10:1
   for(let cycle=2;cycle<=cycles;cycle++){
    phase('lap-'+cycle,'start',3600,(cycle-1)*10800+3600)
    phase('end-'+cycle,null,7200,cycle*10800)
   }
   phase('hidden','hide',1080,cycles*10800)
   phase('reopen','show',18,cycles*10800)
   phase('collected','collect',1,cycles*10800)
   s.status()
  })
  writeFileSync(output,report.join('\n')+'\n')
 }
} finally {
 assert.equal(dirname(realpathSync(work)),parent)
 assert.equal(realpathSync(work),work)
 rmSync(work,{recursive:true})
}
