// Compare unmodified, full-size gallery captures. Report all pixel changes,
// including the version digit. Requires both builds' gallery output.
import {readFileSync,writeFileSync,mkdirSync} from 'node:fs'
import {spawnSync} from 'node:child_process'
import {join} from 'node:path'
import assert from 'node:assert/strict'
import {hash} from '../../tools/delivery.mjs'

const {version,loadVersion}=JSON.parse(readFileSync('.lock'))
const baseline=20104
assert.equal(loadVersion,20105)
const directory=id=>'dist/visuals/emulator-'+id
const result={version,loadVersion,baseline,compared:0,unchanged:0,versionOnly:0,other:{},series:{}}
for (const layout of ['zhCN','enUS','small']) {
  const original=join(process.argv[2]??directory(baseline),layout)
  const current=join(directory(loadVersion),layout)
  const manifest=dir=>JSON.parse(readFileSync(join(dir,'frames.json')))
  const a=manifest(original),b=manifest(current)
  assert.deepEqual(a.spec,b.spec)
  assert.deepEqual(a.build,b.build)
  assert.deepEqual(Object.keys(a.frames).sort(),Object.keys(b.frames).sort())
  const scale=b.spec.scale
  const series=result.series[layout]={checked:0,changes:{}}
  for (const id of Object.keys(b.frames).sort()) {
    const left=join(original,id+'.png'),right=join(current,id+'.png')
    const verify=(path,frame)=>assert.equal(hash(readFileSync(path)),frame.sha256,path)
    verify(left,a.frames[id]);verify(right,b.frames[id])
    result.compared++
    series.checked++
    if (a.frames[id].sha256===b.frames[id].sha256) {result.unchanged++;continue}
    const sample=spawnSync(process.env.MAGICK||'magick',['compare','-metric','AE','-highlight-color','white',
      '-lowlight-color','black',left,right,'-format','%@\n','info:'],{encoding:'utf8',windowsHide:true,timeout:30000})
    if (sample.error) throw sample.error
    assert.ok(sample.status===0||sample.status===1,sample.stderr||String(sample.status))
    const count=Number(sample.stderr.trim().split(/\s+/)[0])
    if (count===0) {result.unchanged++;continue}
    assert.ok(Number.isFinite(count)&&count>0)
    const boundary=sample.stdout.trim().split(/\s+/)[0]
    const match=/^(\d+)x(\d+)\+(\d+)\+(\d+)$/.exec(boundary)
    assert.ok(match,boundary)
    const [w,h,x,y]=match.slice(1).map(Number)
    // The version label begins at (1030,30) in the centered window. The
    // gallery's drag test moves the entire window from (728,81) to (754,99).
    const delta=(from,to)=>id==='controls-drag'?Math.round(to*scale)-Math.round(from*scale):0
    const dx=delta(728,754),dy=delta(81,99)
    if (x-dx>=Math.floor(1090*scale)&&x+w-dx<=Math.ceil(1145*scale)&&y-dy>=Math.floor(75*scale)&&y+h-dy<=Math.ceil(95*scale)) {
      result.versionOnly++
      const key=count+'px '+boundary
      series.changes[key]=(series.changes[key]??0)+1
    } else result.other[layout+'/'+id]={count,boundary}
  }
  console.log(layout,JSON.stringify(series))
}
const path=join('docs','experiments',String(loadVersion))
mkdirSync(path,{recursive:true})
writeFileSync(join(path,'input-gallery.json'),JSON.stringify(result,null,2)+'\n')
console.log(result.compared,'compared,',Object.keys(result.other).length,'outside the version field')
