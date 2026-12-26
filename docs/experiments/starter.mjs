// Reproduce the two manuals without touching an installed addon.
import {execFileSync} from 'node:child_process'
import {cpSync, mkdtempSync, mkdirSync, readFileSync, realpathSync, rmSync, writeFileSync} from 'node:fs'
import {join, dirname} from 'node:path'
import {tmpdir} from 'node:os'
import assert from 'node:assert/strict'
import {session, wait, move, mouse} from '../../tools/emulator.mjs'
import {runtimeFiles} from '../../tools/package.mjs'

const root=realpathSync(tmpdir()),tmp=mkdtempSync(join(root,'lychee-starter-'))
const run=(exe,...args)=>execFileSync(exe,args,{encoding:'utf8',windowsHide:true})
const node=(...args)=>run(process.execPath,...args)
const command='skills/lycheeui-addon/scripts/new-addon.mjs'
const {loadVersion}=JSON.parse(readFileSync('.lock'))
const output='dist/visuals/emulator-'+loadVersion+'/starter/'
const reports={}
const slug='TrailKit'
function exercise(addon,mode,locale) {
 const key=locale+'-'+mode
 const snapshots=reports[key]={}
 session(addon,{locale,viewport:'660x380'},s=>{
  const use='SlashCmdList.TRAILKIT_LYCHEE_PANEL()'
  const find='local p,b,c,x,tag; for _,v in ipairs({UIParent:GetChildren()}) do '+
    'if v:GetHeight()==188 and v:GetWidth()==400 then assert(not p);p=v;for _,w in ipairs({v:GetChildren()}) do '+
    'if w.SetTone then tag=w elseif w.label and w.GetWidth then local n=w:GetWidth();'+
    'if n==180 then b=w elseif n==156 then c=w elseif n==40 then x=w end end end end end; '+
    'assert(p and b and c and x and tag,"missing starter controls"); '
  const test=code=>assert.equal(String(s.lua(find+'return ('+code+') and 1 or 0')).trim(),'1',code)
  function snap(name) {
   s.actions(wait(24))
   snapshots[name]=s.capture(output+key+'-'+name+'.png')
  }
  function point(target) {
   const coords=String(s.lua(find+'local x,y='+target+':GetCenter();return x,UIParent:GetHeight()-y')).trim().split(/\s+/).map(Number)
   assert.equal(coords.length,2)
   return coords
  }
  const click=target=>{
   const pt=point(target)
   s.actions(move(...pt),wait(14),mouse("down",...pt),wait(10),mouse("up",...pt),move(10,10),wait(20))
  }
  s.lua(use)
  snap('initial')
  test('p:IsShown() and not b.active and LycheeUI2.version=='+loadVersion)
  const xy=point('b')
  s.actions(move(...xy));snap('hover')
  s.actions(mouse('down',...xy));snap('press')
  s.actions(mouse('up',...xy),move(10,10));snap('ready')
  test('b.active and not b._selectionDot and tag.label:GetText()=="'+(locale==='zhCN'?'已就绪':'Ready')+'"')
  click('c');snap('teal')
  assert.notEqual(snapshots.ready,snapshots.teal)
  click('x');test('not p:IsShown()')
  s.lua(use);snap('reopen')
  test('p:IsShown() and b.active')
  click('b');click('c');snap('reset')
  test('not b.active')
  assert.equal(snapshots.reset,snapshots.initial,key+' reset')
  assert.equal(snapshots.reopen,snapshots.teal,key+' reopen')
  assert.deepEqual(snapshots,reports[locale+'-source'],key)
  s.status()
 })
 console.log(key,'passed')
}
try {
 const standalone=join(tmp,'LycheeUI')
 for(const path of [...runtimeFiles(),'LycheeUI.toc']) cpSync(path,join(standalone,path))
 const source=join(tmp,'source',slug)
 node(command,source,'--interface','120107','--library','.')
 const linked=join(tmp,'linked',slug)
 node(command,linked,'--interface','120107','--standalone')
 const variants={source,linked:[standalone,linked]}
 for(const path of [source,linked]) assert.ok(JSON.parse(node('tools/agent.mts','check',path,'--strict')).ok)
 for(const mode of ['dynamic','auto','static']){
  const path=join(tmp,mode)
  mkdirSync(path)
  const zip=join(path,'addon.zip')
  node('tools/build.mjs',source,'--mode',mode,'--strict','--out',zip)
  run('tar','-xf',zip,'-C',path)
  variants[mode]=join(path,slug)
  assert.deepEqual(readFileSync(join(variants[mode],'Main.lua')),readFileSync(join(source,'Main.lua')))
 }
 for(const locale of ['zhCN','enUS'])for(const [mode,path] of Object.entries(variants)) exercise(path,mode,locale)
 mkdirSync('docs/experiments/'+loadVersion,{recursive:true})
 writeFileSync('docs/experiments/'+loadVersion+'/starter.json',JSON.stringify(reports,null,2)+'\n')
} finally {
 assert.equal(dirname(realpathSync(tmp)),root)
 assert.equal(realpathSync(tmp),tmp)
 rmSync(tmp,{recursive:true})
}
