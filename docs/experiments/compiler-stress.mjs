// Run from the SDK root. The generated Lua is entirely local and deterministic.
import assert from 'node:assert/strict'
import { execFileSync } from 'node:child_process'
import { createHash } from 'node:crypto'
import { mkdirSync, mkdtempSync, readFileSync, readdirSync, realpathSync, rmSync, writeFileSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { dirname, join, resolve } from 'node:path'
import { parseArgs } from 'node:util'

const { values } = parseArgs({ options:{ small:{type:'boolean'}, output:{type:'string'}, library:{type:'string'}, against:{type:'string'}, cpu:{type:'boolean'}, rounds:{type:'string'} } })
const current=values.library ? resolve(values.library) : resolve(import.meta.dirname,'../..')
const temp=realpathSync(tmpdir())
const work=mkdtempSync(join(temp,'lychee-stress-'))
const id='StressKit', source=join(work,id)
const seed=0x4c594332, pages=values.small?4:64, perPage=values.small?32:256
const rounds=Number(values.rounds??(values.small?2:3)), distinct=pages*perPage/4
assert.ok(Number.isInteger(rounds) && rounds>=1 && rounds<=12)
if(values.cpu) assert.equal(process.platform,'win32','--cpu measures Windows process time')
const hash=bytes=>createHash('sha256').update(bytes).digest('hex')
const read=path=>readFileSync(path)
function snapshot(folder) {
  const names=readdirSync(folder,{recursive:true,withFileTypes:true}).filter(e=>e.isFile())
    .map(e=>join(e.parentPath,e.name).slice(folder.length+1).replaceAll('\\','/')).sort()
  return Object.fromEntries(names.map(p=>[p,hash(read(join(folder,p)))]))
}
function create() {
  mkdirSync(source)
  let state=seed
  function random(n) {
    state^=state<<13;state^=state>>>17;state^=state<<5
    return (state>>>0)%n
  }
  const toc=['## Interface: 120107','## Version: 1','Libs\\LycheeUI\\embeds.xml','Init.lua']
  writeFileSync(join(source,'Init.lua'),`local addon,ns=...
ns.ui=ns.LycheeUI:CreateContext({addon=addon,reducedMotion=true,styleStats=true})
ns.rows={}
`)
  const suffix='rounded-md label-content bg-card hover:bg-field selected:bg-selected selected:hover:bg-accent pressed:bg-accent-pressed'
  const ids=Array.from({length:pages*perPage},(_,i)=>i%distinct)
  for(let i=ids.length-1;i>0;i--){
    const j=random(i+1)
    ;[ids[i],ids[j]]=[ids[j],ids[i]]
  }
  for(let p=0;p<pages;p++) {
    const name='Page'+p+'.lua'
    toc.push(name)
    const rows=['local _,ns=...','local r=ns.rows','local function d(w) return "w-"..w.." h-41 '+suffix+'" end']
    for(let j=0;j<perPage;j++) {
      const k=ids.pop(),w=96+k%256,h=32+Math.floor(k/256)
      const size=`w-${w} h-${h}`
      const classes=[`"${size} ${suffix}"`,`("${size} " .. "${suffix}")`,`{"${size}","${suffix}"}`,`[=[${size} ${suffix}]=]`][random(4)]
      rows.push(`r[#r+1]={w=${w},h=${h},classes=${classes}}`)
    }
    for(let j=0;j<4;j++){
      const w=400+p*4+j
      rows.push(`r[#r+1]={dynamic=true,w=${w},h=41,classes=(function(f) return f(${w}) end)(d)}`)
    }
    writeFileSync(join(source,name),rows.join('\n')+'\n')
  }
  writeFileSync(join(source,id+'.toc'),toc.join('\n')+'\n')
}

const exec=(cwd,exe,args)=>execFileSync(exe,args,{cwd,encoding:'utf8',maxBuffer:32*1024*1024,windowsHide:true}).trim()
const lua=process.env.LUA51||'lua'
let reference
function exercise(root,dir,mode) {
  const file=join(import.meta.dirname,'compiler-stress.lua')
  const v=JSON.parse(values.cpu ? exec(root,'pwsh',['-NoProfile','-NoLogo','-NonInteractive','-File',
    join(import.meta.dirname,'measure-lua.ps1'),file,dir,mode]) : exec(root,lua,[file,dir,mode]))
  assert.equal(v.rows,pages*(perPage+4))
  assert.equal(v.dynamic,pages*4)
  const result=[v.rows,v.interactions,v.dynamic,v.checksum,v.nodes,v.unchanged]
  reference??=result
  assert.deepEqual(result,reference,mode)
  assert.equal(v.compiled+v.parsed+v.cached+v.unchanged,v.rows)
  if(mode==='auto'||mode==='static') {
    assert.equal(v.compiled,pages*perPage-v.unchanged)
    assert.equal(v.parsed,pages*4)
  } else assert.equal(v.compiled,0)
  return v
}

try {
  create()
  const input=snapshot(source)
  function record(root) {
    const {version,loadVersion}=JSON.parse(read(join(root,'.lock')))
    return {root,report:{version,loadVersion,compilerSha256:hash(read(join(root,'tools/compile.mjs'))),
      node:process.version,lua:exec(root,lua,['-e','print(_VERSION)']),seed,pages,perPage,
      distinct,staticRows:pages*perPage,dynamicRows:pages*4,rounds,sourceFiles:Object.keys(input).length,
      sourceSha256:hash(JSON.stringify(input)),sourceUnchanged:true,reproducible:rounds>1,sha256:{},samples:[]}}
  }
  const candidate=record(current),baseline=values.against&&record(resolve(values.against))
  const plans=baseline?[baseline,candidate]:[candidate]
  const modes=['source','dynamic','auto','static']
  for(let round=1;round<=rounds;round++){
    for(const mode of modes) for(const {root,report} of plans) {
      const {sha256:digest,samples}=report
      if(mode==='source') samples.push({round,mode,runtime:exercise(root,source,mode)})
      else {
        const zip=join(work,mode+'.zip')
        const start=performance.now()
        const v=JSON.parse(exec(root,process.execPath,['tools/build.mjs',source,'--strict','--mode',mode,'--out',zip]))
        const wallMs=+(performance.now()-start).toFixed(2)
        assert.equal(v.keys,distinct)
        assert.equal(v.compiled,mode==='dynamic'?0:distinct)
        assert.equal(v.uses,perPage*pages)
        assert.equal(v.diagnostics.length,pages*4)
        assert.ok(v.diagnostics.every(r=>r.kind==='dynamic'))
        const key=hash(read(zip))
        digest[mode]??=key
        assert.equal(key,digest[mode],mode+' byte drift')
        const dir=join(work,mode+round+'-'+(root===current?'current':'before'))
        mkdirSync(dir)
        exec(root,'tar',['-xf',zip,'-C',dir])
        const addon=join(dir,id)
        for(const [path,before] of Object.entries(input)) if(path.endsWith('.lua')) assert.equal(hash(read(join(addon,path))),before)
        const {ms,nodePeakKiB,zipBytes,compiled,generatedBytes}=v
        samples.push({round,mode,build:{ms,wallMs,nodePeakKiB,zipBytes,compiled,generatedBytes},runtime:exercise(root,addon,mode)})
      }
      assert.deepEqual(snapshot(source),input,'source modified by '+mode)
    }
    modes.push(modes.shift())
    plans.reverse()
  }
  if(baseline && values.output) {
    assert.ok(values.output.endsWith('.json'))
    writeFileSync(values.output.slice(0,-5)+'-reference.json',JSON.stringify(baseline.report,null,2)+'\n')
  }
  const report=baseline && !values.output ? [baseline.report,candidate.report] : candidate.report
  const json=JSON.stringify(report,null,2)+'\n'
  if(values.output) writeFileSync(values.output,json)
  else process.stdout.write(json)
} finally {
  if(dirname(realpathSync(work))!==temp || realpathSync(work)!==work) throw Error('Unexpected temp path')
  rmSync(work,{recursive:true,force:true})
}
