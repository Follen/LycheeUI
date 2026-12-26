// Run from the source root, with the extracted 2.0.0 standalone tree in
// dist/before-20104/LycheeUI. Only the temporary gallery copy is changed.
import assert from 'node:assert/strict'
import {execFileSync} from 'node:child_process'
import {copyFileSync, mkdirSync, readFileSync, writeFileSync} from 'node:fs'
import {join, resolve} from 'node:path'
import {stage, session, move, mouse, wait, root} from '../../tools/emulator.mjs'

const baseline=resolve(process.argv[2]??'dist/before-20104/LycheeUI')
const old=JSON.parse(readFileSync(join(baseline,'.lock')))
const current=JSON.parse(readFileSync(join(root,'.lock')))
assert.equal(old.loadVersion,20104)
assert.equal(current.loadVersion,20105)
for(const dir of [baseline,root]) execFileSync(process.execPath,['tests/verify_snapshot.mjs',dir],{cwd:root,windowsHide:true})

const output='dist/visuals/emulator-'+current.loadVersion+'/inputs/'
const viewport='800x440'
function run(mode,snapshot) {
  const before=snapshot===old
  const result={version:snapshot.version,loadVersion:snapshot.loadVersion,mode,viewport,frames:{},states:{}}
  stage('examples/LycheeGallery',addon=>{
    if(before) for(const {path} of old.runtimeFiles) {
      copyFileSync(join(baseline,path),join(addon,'Libs/LycheeUI',path))
    }
    session(addon,{viewport},s=>{
      const lua=src=>String(s.lua(src)).trim()
      const snap=key=>{ result.frames[key]=s.capture(output+snapshot.loadVersion+'-'+mode+'-'+key+'.png') }
      const click=what=>{
        const xy=lua('local b=InputProbe.field.'+what+';local x,y=b:GetCenter();return math.floor(.5+x*b:GetEffectiveScale()),math.floor(.5+UIParent:GetHeight()*UIParent:GetEffectiveScale()-y*b:GetEffectiveScale())').split(/\s+/).map(Number)
        assert.equal(xy.length,2)
        assert.ok(xy.every(Number.isFinite))
        s.actions(move(...xy),wait(4),mouse('down',...xy),wait(4),mouse('up',...xy),move(4,4),wait(16))
      }
      const state=(key,operation='')=>{
        const text=lua('local t=InputProbe;local f=t.field;'+operation+' return table.concat({f.box:GetText(),tostring(f.placeholder:IsShown()),tostring(f.clear:IsShown()),t.program,t.user,t.calls,t.last},"|")')
        const [value,hint,clear,program,user,calls,last]=text.split('|')
        return result.states[key]={value,hint:hint==='true',clear:clear==='true',program:+program,user:+user,calls:+calls,last}
      }
      const check=(key,value,calls,last)=>{
        const row=result.states[key]
        assert.deepEqual([row.value,row.hint,row.clear,row.calls,row.last],[value,!value,!!value,calls,last],key+' '+JSON.stringify(row))
      }
      result.client=lua(`LycheeGallery.screen:Hide()
        local t={program=0,user=0,calls=0,last="-"} InputProbe=t
        local ui=LycheeUI2:CreateContext({addon="LycheeGallery",reducedMotion=true})
        local p=CreateFrame("Frame",nil,UIParent)
        p:SetAllPoints();p:SetFrameStrata("DIALOG")
        local bg=p:CreateTexture(nil,"BACKGROUND")
        bg:SetAllPoints();bg:SetColorTexture(.055,.059,.066,1)
        local f=ui.C.SearchBox(p,300,"Search",function(q) t.calls=t.calls+1;t.last=q end)
        t.field=f;t.ui=ui;f:SetPoint("CENTER")
        f.box:HookScript("OnTextChanged",function(_,user) if user then t.user=t.user+1 else t.program=t.program+1 end end)
        local ver,build,_,toc=GetBuildInfo()
        assert(LycheeUI2.version==${snapshot.loadVersion})
        return table.concat({ver,build,toc},"/")`)
      s.actions(move(4,4),wait(18))
      state('empty');check('empty','',0,'-');snap('empty')
      state('inline','assert(f:SetValue("preset"))')
      s.actions(wait(14))
      state('delivered');snap('filled')
      const extra=result.states.delivered.calls
      if(!before) {
        check('inline','preset',0,'-')
        check('delivered','preset',0,'-')
      }
      click('clear');state('cleared');check('cleared','',extra+1,'');snap('cleared')
      click('box');s.actions({kind:'char_input',text:'a'},wait(5))
      state('typed');check('typed','a',extra+2,'a')
      click('clear');state('clearedAgain');check('clearedAgain','',extra+3,'')
      if(!before) {
        assert.equal(result.frames.empty,result.frames.cleared)
        state('rapid','f:SetValue("first");f:SetValue("next");assert(not f:SetValue("next"))')
        check('rapid','next',3,'')
        state('direct','f.box:SetText("manual")')
        check('direct','manual',4,'manual')
        s.actions(wait(14))
        state('settled');check('settled','manual',4,'manual')
        // Some clients apply SetMaxLetters only to keyboard edits. Compare to
        // an unwrapped native box on this client, not a guessed truncation.
        result.nativeLimit=lua('local b=CreateFrame("EditBox",nil,UIParent);b:Hide();b:SetAutoFocus(false);b:SetMaxLetters(3);b:SetText("long");return b:GetText()')
        assert.ok(['long','lon'].includes(result.nativeLimit))
        state('limit','f.box:SetMaxLetters(3);f:SetValue("long")')
        check('limit',result.nativeLimit,4,'manual')
        lua('local t=InputProbe; t.field:Release()')
        s.actions(wait(15))
        assert.equal(lua('local t=InputProbe;return t.calls,#t.ui.inputs,t.ui.Motion:Count()').replace(/\s+/g,' '),'4 0 0')
      }
      result.errors=s.status().lua_error_count
    })
  },mode)
  console.log(snapshot.loadVersion,mode,result.client,JSON.stringify(result.states.inline),JSON.stringify(result.states.delivered))
  return result
}
const runs=[run('dynamic',old),run('dynamic',current),run('static',current)]
assert.deepEqual(runs[1].states,runs[2].states)
assert.deepEqual(runs[1].frames,runs[2].frames)
const dir=join(import.meta.dirname,String(current.loadVersion))
mkdirSync(dir,{recursive:true})
writeFileSync(join(dir,'input-emulator.json'),JSON.stringify(runs,null,2)+'\n')
