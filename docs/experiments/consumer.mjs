// Replay of the addon written from the portable SDK and Skill alone.
// The original game art is unnecessary. Both private files come from StudioKit.
import {execFileSync} from 'node:child_process'
import {copyFileSync,mkdirSync,mkdtempSync,readFileSync,realpathSync,rmSync,writeFileSync} from 'node:fs'
import {tmpdir} from 'node:os'
import {join,dirname} from 'node:path'
import assert from 'node:assert/strict'
import {root,session,wait,move,mouse,lychee} from '../../tools/emulator.mjs'

const temp=realpathSync(tmpdir()),work=mkdtempSync(join(temp,'lychee-moonwatch-'))
const run=(app,...args)=>execFileSync(app,args,{cwd:root,encoding:'utf8',windowsHide:true}).trim()
const node=(...args)=>run(process.execPath,...args)
const file=(...args)=>readFileSync(join(...args))
const {version,loadVersion}=JSON.parse(file(root,'.lock'))
const output='dist/visuals/emulator-'+loadVersion+'/consumer/'
const report={version,loadVersion,viewport:'660x380',locale:'zhCN',adapter:'warp',builds:{},objects:{},frames:{}}
const id='MoonWatch'
function exercise(mode,dir) {
 const counts=run(process.env.LUA51||'lua','tests/fixtures/moonwatch-smoke.lua',dir).split(/\s+/).map(Number)
 assert.equal(counts.length,2)
 report.objects[mode]={initial:counts[0],afterTenCycles:counts[1]}
 const frames=report.frames[mode]={}
 session(dir,{viewport:'660x380'},s=>{
 const open='SlashCmdList.MOONWATCH_LYCHEE_PANEL()'
 s.lua(open)
 const read=expr=>String(s.lua('local p=MoonWatchPanel;'+expr)).trim()
 const initialTint=read('return p.ui:GetToken("primary")[1]')
 const pt=name=>read('local x,y=p.'+name+':GetCenter();return x,UIParent:GetHeight()-y').split(/\s+/).map(Number)
 function click(name){
 const a=pt(name)
 s.actions(move(...a),wait(15),mouse('down',...a),wait(12),mouse('up',...a),move(10,10),wait(24))
 }
 function snap(name,ready=false,theme=false,skin=false){
 s.actions(wait(22))
 const value=read('local _,_,_,id=p.ui:GetMaterial(p.action,"surface");return p.action.label:GetText().."/"..p.action:GetHeight().."/"..p.ui:GetToken("primary")[1].."/"..id')
 const hash=s.capture(output+mode+'-'+name+'.png')
 assert.ok(hash)
 assert.equal(value,[ready?'撤销确认':'标记就绪',theme?52:40,theme?0.035:initialTint,skin?'rock':'mist'].join('/'))
 frames[name]={value,hash}
 if(mode!=='source')assert.deepEqual(frames[name],report.frames.source[name])
 }
 snap('initial')
 const xy=pt('action')
 s.actions(move(...xy));snap('hover')
 s.actions(mouse('down',...xy));snap('pressed')
 s.actions(mouse('up',...xy),move(10,10));snap('ready',true)
 click('palette');snap('theme',true,true)
 click('skin');snap('texture',true,true,true)
 click('close');assert.equal(read('return p.frame:IsShown() and 1 or 0'),'0')
 s.lua(open);snap('reopen',true,true,true)
 click('skin');snap('clear',true,true)
 click('action');click('palette');snap('reset')
 assert.deepEqual(frames.initial,frames.reset,mode+" retained changed artwork")
 assert.notEqual(frames.hover.hash,frames.pressed.hash)
 assert.notEqual(frames.initial.hash,frames.ready.hash)
 assert.equal(frames.theme.hash,frames.clear.hash)
 assert.notEqual(frames.texture.hash,frames.clear.hash)
 assert.equal(frames.texture.hash,frames.reopen.hash)
 s.status()
 })
}

try {
 const source=join(work,id)
 node('skills/lycheeui-addon/scripts/new-addon.mjs',source,'--library','.', '--interface','120107')
 const toc=join(source,id+'.toc')
 writeFileSync(toc,file(toc).toString().replace('Main.lua','Materials.lua\nMain.lua'))
 copyFileSync(join(root,'tests/fixtures/moonwatch.lua'),join(source,'Main.lua'))
 copyFileSync(join(root,'tests/fixtures/moonwatch-materials.lua'),join(source,'Materials.lua'))
 mkdirSync(join(source,'Swatches'))
 for(const name of ['Silk.tga','Grain.tga']) copyFileSync(join(root,'examples/StudioKit/Swatches',name),join(source,'Swatches',name))
 writeFileSync(join(source,'lycheeui.json'),JSON.stringify({materials:{source:'Materials.lua',atlas:true,exclusiveDir:'Swatches'}}))
 const check=JSON.parse(node('tools/agent.mts','check',source,'--strict'))
 assert.ok(check.ok && !check.diagnostics.length)
 assert.equal(check.keys,3)
 const original=file(source,'Main.lua')
 exercise('source',source)
 for (const mode of ['dynamic','auto','static']) {
  const dir=join(work,mode),zip=join(work,mode+'.zip'),addon=join(dir,id)
  mkdirSync(dir)
  const pack=JSON.parse(node('tools/build.mjs',source,'--strict','--mode',mode,'--out',zip))
  run('tar','-xf',zip,'-C',dir)
  const manifest=file(addon,id+'.toc').toString().trim().split(/\r?\n/).filter(p=>p&&!p.startsWith('#')).map(p=>p.replaceAll('\\','/'))
  assert.deepEqual(manifest,['Libs/LycheeUI/embeds.xml',...(mode==='static'?['Generated/Styles.lua']:[]),'Materials.lua','Main.lua'])
  assert.deepEqual(file(addon,'Main.lua'),original)
  assert.deepEqual(file(source,'Main.lua'),original)
  assert.equal(pack.materials.compiled,mode==='static')
  assert.equal(pack.compiled,mode==='static'?3:0)
  report.builds[mode]={manifest,styles:pack.compiled,pooledMaterials:pack.materials.pooled??0}
  if(mode==='static'){
   assert.equal(pack.materials.pooled,2)
   const result=lychee('emulate','run','--addon',addon,'--blizzard-ui','minimal','--slash','/moonwatch','--frames','30')
   const errors=result.receipt?.lua_errors||result.lua_errors||[]
   assert.equal(errors.length,0)
   report.slash='/moonwatch'
  }
  exercise(mode,addon)
 }
 writeFileSync(join(root,'docs/experiments',String(loadVersion),'consumer.json'),JSON.stringify(report,null,2)+'\n')
 console.log('MoonWatch: 36 captures, 4 exact resets and 40 reuse cycles passed')
} finally {
 assert.equal(realpathSync(work),work)
 assert.equal(dirname(work),temp)
 rmSync(work,{recursive:true})
}
