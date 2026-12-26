import {test} from 'node:test'
import assert from 'node:assert/strict'
import {readFileSync} from 'node:fs'

const read=file=>readFileSync(file,'utf8')
const {version,loadVersion,runtimeFiles}=JSON.parse(read('.lock'))
const folder='docs/experiments/'+loadVersion+'/'
const report=read('docs/input-events.md')
const csv=name=>read(folder+name+'.csv').trim().split(/\r?\n/).slice(1).map(line=>line.split(','))

test('release evidence covers both packages, both compile modes and all advertised interfaces',()=>{
  const evidence=JSON.parse(read(folder+'packages-final.json'))
  assert.deepEqual([evidence.version,evidence.loadVersion],[version,loadVersion])
  for (const id of ['standalone','embed','static','dynamic']) {
    const pkg=evidence.packages[id]
    assert.equal(pkg.runtimeFiles,runtimeFiles.length)
    assert.deepEqual(pkg.inputEvents,['sync','later','none','set','both'])
  }
  assert.deepEqual(evidence.upgrades,[20000,20001,20100,20101,20102,20103,20104])
  const toc=read('LycheeUI.toc').match(/^## Interface: (.+)$/m)[1].split(',').map(Number)
  assert.deepEqual(evidence.clients.map(row=>row.interface).sort(),toc.sort())
  assert.equal(evidence.consumers.length,4)
  for (const row of [...evidence.clients,...evidence.consumers]) {
    assert.equal(row.issues,0)
    assert.deepEqual(row.diagnostics,[])
  }
  assert.deepEqual(Object.keys(evidence.sameRender),['ready','selected','blue','compact'])
  assert.equal(new Set(Object.values(evidence.sameRender)).size,4)
  for (const sha of [...Object.values(evidence.sameRender),evidence.gallery]) assert.match(sha,/^[0-9a-f]{64}$/)
})

test('the recorded emulator run reproduces the stale search and checks both shipped modes',()=>{
  const [before,dynamic,compiled]=JSON.parse(read(folder+'input-emulator.json'))
  assert.deepEqual([before.loadVersion,before.version],[20104,'2.0.0'])
  assert.equal(before.states.inline.hint,true)
  assert.equal(before.states.inline.clear,false)
  assert.equal(before.states.delivered.calls,1)
  assert.deepEqual([dynamic.mode,compiled.mode],['dynamic','static'])
  assert.deepEqual(dynamic.states,compiled.states)
  assert.deepEqual(dynamic.frames,compiled.frames)
  for(const run of [dynamic,compiled]) {
    assert.deepEqual([run.loadVersion,run.version],[loadVersion,version])
    assert.equal(run.errors,0)
    assert.equal(run.client,before.client)
    assert.equal(run.frames.empty,run.frames.cleared)
    assert.notEqual(run.frames.empty,run.frames.filled)
    for(const [key,row] of Object.entries(run.states)) {
      assert.equal(row.hint,!row.value,key)
      assert.equal(row.clear,!!row.value,key)
    }
    const s=run.states
    assert.equal(s.inline.program,0)
    assert.equal(s.delivered.program,1)
    assert.deepEqual([s.inline.calls,s.delivered.calls,s.cleared.calls,s.typed.calls,s.clearedAgain.calls],[0,0,1,2,3])
    assert.equal(s.typed.user,1)
    assert.deepEqual([s.rapid.calls,s.direct.calls,s.settled.calls,s.limit.calls],[3,4,4,4])
    assert.equal(s.limit.value,run.nativeLimit)
  }
})

test('recorded input calls count native work separately from timed operations',()=>{
  const rows=csv('input-calls')
  const expected={typing:[1,0,0,0,1],prefill:[2,1,0,0,0],same:[1,0,0,0,0],direct:[1,1,0,0,1],clear:[2,1,2,2,2]}
  for(const [key,counts] of Object.entries(expected)) {
    const [old,current]=rows.filter(row=>row[1]===key)
    assert.equal(+old[0],20104)
    assert.equal(+current[0],loadVersion)
    assert.equal(+current[2],10000)
    assert.equal(old[2],current[2])
    assert.equal(old.at(-1),current.at(-1))
    assert.deepEqual(current.slice(3).map(v=>+v/10000),counts)
    for(let i=3;i<current.length;i++) assert.ok(+current[i]<=+old[i])
  }
})

test('native stress replay checks silent calls, retained heap and idle motion',()=>{
  const native=csv('input-native')
  const paired=csv('input-same')
  for (const build of [20104,loadVersion]) {
    const rows=native.filter(row=>+row[1]===build)
    assert.equal(rows.length,15)
    const cpu={changed:0,same:0}
    let count=0
    for(let round=1;round<=5;round++) {
      const group=rows.filter(row=>+row[0]===round)
      assert.deepEqual(group.map(row=>row[2]),['prefill','same','prefillRepeat'])
      for(const row of group) {
        const same=row[2]==='same'
        const attempts=Number(row[3])*Number(row[4])
        assert.equal(attempts,same?160000:64000)
        if(!same)count+=attempts
        assert.equal(+row[6],build===20104&&!same?attempts:0)
        assert.equal(row[7],row[8])
        assert.equal(+row[9],0)
        cpu[same?'same':'changed']+=+row[5]
      }
    }
    assert.equal(count,640000)
    assert.ok(report.includes('| '+build+' | '+cpu.changed+' | '+cpu.same+' | '+(cpu.changed+cpu.same)+' |'))
    const samples=paired.filter(row=>+row[1]===build)
    assert.equal(new Set(samples.map(row=>+row[0])).size,10)
    assert.equal(samples.length,10)
    for (const row of samples) {
      assert.equal(+row[2],1152000)
      assert.ok(+row[3]>0)
      assert.deepEqual(row.slice(-2),['0','0'])
    }
    const total=samples.reduce((sum,row)=>sum+Number(row[3]),0)
    assert.ok(report.includes(total.toLocaleString('en-US')+' '))
  }
})

test('the current 14-page gallery has no changes outside the version label',()=>{
  const gallery=JSON.parse(read(folder+'input-gallery.json'))
  assert.deepEqual([gallery.baseline,gallery.loadVersion,gallery.version],[20104,loadVersion,version])
  assert.equal(gallery.compared,204)
  assert.equal(gallery.versionOnly+gallery.unchanged,gallery.compared)
  assert.deepEqual(gallery.other,{})
  for(const locale of ['zhCN','enUS','small']) assert.equal(gallery.series[locale].checked,68)
})

test('input timings and heap statements can be recomputed from both builds',()=>{
  const rows=csv('input-events')
  const labels={typing:'输入非空文字',prefill:'静默回填',same:'同值回填',raw:'直接写入',clear:'输入并点击清空',
    validation:'实时校验',reset:'校验框回填',color:'更换颜色',label:'普通标签更新',labelSame:'普通标签同值'}
  assert.ok(report.includes('LycheeUI '+version+' · Build '+loadVersion))
  for(const [key,name] of Object.entries(labels)) {
    const [old,now]=[20104,loadVersion].map(build=>{
      const samples=rows.filter(row=>row[0]===key && +row[1]===build)
      assert.equal(samples.length,9)
      assert.equal(new Set(samples.map(r=>r[2])).size,9)
      const n=+samples[0][3]
      for(const row of samples) {
        assert.equal(+row[3],n)
        assert.equal(+row[8],0,'unexpected new UI objects')
        assert.equal(+row[7],0,'unexpected retained heap')
        assert.equal(+row[9],n*(key==='clear'?2:key==='typing'||key==='raw'?1:0))
      }
      const wall=samples.map(r=>+r[4]).sort((a,b)=>a-b)[4]
      const cpu=samples.reduce((sum,r)=>sum+Number(r[5]),0)/samples.length
      return {count:n*samples.length,wall:wall.toFixed(3),cpu:cpu.toFixed(3)}
    })
    assert.equal(old.count,now.count)
    const line='| '+[name,old.count,old.wall,now.wall,old.cpu,now.cpu].join(' | ')+' |'
    assert.ok(report.includes(line),line)
  }
  for(const name of ['mount','mountBound','mountPlain']) {
    const [old,now]=rows.filter(row=>row[0]===name)
    assert.equal(now[3],'128')
    assert.equal(now[8],old[8])
    assert.ok(+now[7]<=+old[7])
  }
})
