// Recompute the published numbers without rerunning Windows-only experiments.
// This checks recorded evidence. Rendering it again remains a separate step.
import {test} from 'node:test'
import assert from 'node:assert/strict'
import {readFileSync} from 'node:fs'
import {hash} from '../tools/delivery.mjs'

const read=path=>readFileSync(path,'utf8')
const {version,loadVersion}=JSON.parse(read('.lock'))
const report=read('docs/compiler-audit.md')
const data=(name,build=loadVersion)=>JSON.parse(read('docs/experiments/'+build+'/'+name+'.json'))
const modes=['source','dynamic','auto','static']
function median(values) {
  assert.ok(values.length>0 && values.length%2===1 && values.every(Number.isFinite))
  return values.sort((a,b)=>a-b)[values.length>>1]
}

test('the archived 20103–20104 compiler comparison still matches its source and emitted artifacts',()=>{
  // This report predates the input patch. Never relabel a prior benchmark
  // with the current runtime version. A compiler change still requires a rerun.
  const old=data('compiler-stress-reference',20104),now=data('compiler-stress',20104)
  assert.equal(now.loadVersion,20104)
  assert.equal(now.version,'2.0.0')
  assert.ok(report.includes(now.version+' · Build '+now.loadVersion))
  assert.equal(now.compilerSha256,hash(readFileSync('tools/compile.mjs')))
  assert.equal(now.sourceSha256,old.sourceSha256)
  assert.equal(now.rounds,old.rounds)
  const checksum=old.samples[0].runtime.checksum
  for(const entry of [old,now]) {
    assert.ok(entry.sourceUnchanged && entry.reproducible)
    assert.equal(entry.samples.length,entry.rounds*modes.length)
    assert.equal(entry.sha256.auto,entry.sha256.static)
    for(const {mode,runtime,build} of entry.samples) {
      assert.equal(runtime.checksum,checksum)
      assert.equal(runtime.rows,entry.staticRows+entry.dynamicRows)
      assert.equal(runtime.dynamic,entry.dynamicRows)
      assert.equal(runtime.compiled+runtime.parsed+runtime.cached+runtime.unchanged,runtime.rows)
      if(mode==='auto'||mode==='static') {
        assert.equal(runtime.parsed,entry.dynamicRows)
        assert.equal(build.compiled,entry.distinct)
      } else assert.equal(runtime.compiled,0)
    }
  }
  const rows=report.split(/\r?\n/).filter(line=>line.startsWith('|')).map(line=>
    line.split('|').slice(1,-1).map(field=>field.trim().replaceAll('`','').replaceAll(',','')))
  for(const mode of modes) {
    function pick(entry) {
      const group=entry.samples.filter(s=>s.mode===mode)
      assert.equal(new Set(group.map(s=>s.round)).size,entry.rounds)
      return (key,kind='runtime')=>median(group.map(s=>s[kind][key]))
    }
    const a=pick(old),b=pick(now)
    const row=rows.find(fields=>fields.length===8 && fields[0]===(mode==='source'?'源码 / Source':mode))
    const mib=n=>(n/1024).toFixed(2)
    const percent=((b('exerciseCpuMs')/a('exerciseCpuMs')-1)*100).toFixed(1).replace('-','−')+'%'
    assert.deepEqual(row.slice(1),[a('exerciseCpuMs').toFixed(3),b('exerciseCpuMs').toFixed(3),percent,
      mib(a('retainedKiB')),mib(b('retainedKiB')),mib(b('sampleMaxKiB')),mib(b('processPeakKiB'))])
    if (mode==='source') continue
    const build=rows.find(fields=>fields.length===5 && fields[0]===mode)
    assert.deepEqual(build.slice(1),[b('wallMs','build').toFixed(2),mib(b('nodePeakKiB','build')),
      String(b('generatedBytes','build')),String(b('zipBytes','build'))])
  }
})

test('consumer, starter and studio captures agree with reported resets and resource coverage',()=>{
  const pkg=data('consumer')
  assert.equal(pkg.version,version)
  assert.equal(pkg.loadVersion,loadVersion)
  const starter=data('starter'),studio=data('studio')
  for(const mode of modes) {
    const frames=pkg.frames[mode]
    assert.equal(Object.keys(frames).length,9)
    assert.deepEqual(frames,pkg.frames.source)
    assert.deepEqual(frames.initial,frames.reset)
    assert.equal(Object.keys(studio[mode].frames).length,8)
    for (const frame of Object.values(studio[mode].frames)) assert.ok(frame.maxChannelDelta<=1)
    assert.equal(studio[mode].frames.initial.hash,studio[mode].frames.reset.hash)
  }
  for(const locale of ['zhCN','enUS']) for(const mode of [...modes,'linked']) {
    const frames=starter[locale+'-'+mode]
    assert.equal(Object.keys(frames).length,7)
    assert.deepEqual(frames,starter[locale+'-source'])
    assert.equal(frames.initial,frames.reset)
  }
  const replay=data('gallery-recheck',20104)
  assert.equal(replay.build,20104)
  assert.equal(replay.version,'2.0.0')
  assert.equal(replay.compared,replay.same+Object.keys(replay.changed).length)
  assert.equal(replay.compared,Object.values(replay.series).reduce((n,row)=>n+row.checked,0))
  for (const [name,frame] of Object.entries(replay.changed)) {
    assert.match(name,/^(zhCN|enUS|small)\/settings(-\w+)?\.png$/)
    assert.ok(frame.differentPixels>0)
  }
  const key=replay.keyRecorder[replay.build]
  assert.equal(key.composite,key.fresh)
  assert.ok(key.initialMatchesGallery && key.reset)
  assert.equal(replay.resetPixels.length,9)
  for(const row of replay.resetPixels) assert.equal(row.AE,0,row.test)
  const slices=data('material-slices')
  assert.equal(slices.length,8)
  for(const scale of [1,0.8]) {
    const sizes=slices.filter(row=>row.scale===scale).map(s=>[s.width,s.height])
    assert.deepEqual(sizes,[[308,90],[118,154],[18,14],[220,80]])
  }
  for(const {width,frames,changed,delta} of slices) {
    // At 18 × 14 the edge insets overlap. Both clients use the safe fallback.
    assert.deepEqual(frames.map(f=>f.parts),[9,width===18?9:1])
    assert.equal(frames[0].hash,frames[1].hash)
    assert.equal(changed,0)
    assert.equal(delta,0)
  }
  const {slots,missing,errors,...coverage}=data('skin-coverage')
  assert.ok(slots.length>0)
  assert.deepEqual(missing,[])
  assert.equal(errors,0)
  for(const [key,page] of Object.entries(coverage)) {
    assert.ok(page.changed>0 && page.before!==page.after,key)
    assert.equal(page.changed,page.restored,key)
    // Timers and glows continue to advance. The control capture is from an
    // unmodified session at the exact reset tick.
    assert.equal(page.control??page.before,page.reset,key)
  }
})
