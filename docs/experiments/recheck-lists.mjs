// Independent, alternating rerun of the short collection timers. Pipe stdout
// to a separate CSV so the original seven runs remain available.
import assert from 'node:assert/strict'
import {execFileSync} from 'node:child_process'
import {readFileSync} from 'node:fs'
import {resolve,join} from 'node:path'

const root=resolve(import.meta.dirname,'../..')
const old=resolve(process.argv[2]??'dist/before-20103/LycheeUI')
const entries=[['before',old],['after',root]]
const run=(app,...args)=>execFileSync(app,args,{cwd:root,windowsHide:true,encoding:'utf8'}).trim()
for(const [build,path] of entries) {
  assert.equal(JSON.parse(readFileSync(join(path,'.lock'))).loadVersion,build==='before'?20103:20104)
  run(process.execPath,'tests/verify_snapshot.mjs',path)
}
const csv=['round,build,case,n,us,paused_KiB,kept_KiB,nodes,selection,anchors,reads,formats,widths']
const counts=new Map()
for(let round=1;round<=21;round++){
  for(const [build,path] of entries){
    const data=run(process.env.LUA51||'lua','docs/experiments/collections.lua',path).split(/\r?\n/)
    assert.equal(data.length,6)
    for(const row of data){
      const [name,n,micros,,,nodes,...calls]=row.split(',')
      assert.ok(Number(micros)>0 && nodes==='0')
      if(!counts.has(name)) counts.set(name,[n,...calls])
      assert.deepEqual([n,...calls],counts.get(name),name)
      csv.push([round,build,row].join(','))
    }
  }
  entries.reverse()
}
assert.equal(counts.size,6)
process.stdout.write(csv.join('\n')+'\n')
