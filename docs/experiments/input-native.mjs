// Windows maintainer experiment. The test driver, never the library, owns
// the frame loop. Process CPU includes emulator dispatch and frame work.
import {execFileSync} from 'node:child_process'
import {copyFileSync,readFileSync,mkdirSync,writeFileSync} from 'node:fs'
import {join,resolve} from 'node:path'
import assert from 'node:assert/strict'
import {root,stage,session,wait} from '../../tools/emulator.mjs'

const previous=resolve(process.argv[2]??'dist/before-20104/LycheeUI')
const rounds=Number(process.argv[3]??5)
assert.ok(Number.isInteger(rounds)&&rounds>0)
const rows=['round,build,mode,frames,fields,cpu_ms,queries,heap_before_KiB,heap_after_KiB,motion']
const builds=[previous,root].map(dir=>{
  execFileSync(process.execPath,['tests/verify_snapshot.mjs',dir],{cwd:root,windowsHide:true})
  return {dir,...JSON.parse(readFileSync(join(dir,'.lock')))}
})
assert.deepEqual(builds.map(b=>b.loadVersion),[20104,20105])
const cpu=pid=>Number(execFileSync('pwsh',['-NoLogo','-NoProfile','-NonInteractive','-Command',
  '(Get-Process -Id '+Number(pid)+').TotalProcessorTime.Ticks'],{windowsHide:true,encoding:'utf8'}).trim())/10000

function trial(build,round) {
  stage('examples/LycheeGallery',addon=>{
    if(build.dir!==root)for(const {path} of build.runtimeFiles) {
      copyFileSync(join(build.dir,path),join(addon,'Libs/LycheeUI',path))
    }
    session(addon,{viewport:'880x380'},s=>{
      const lua=code=>String(s.lua(code)).trim()
      lua(`LycheeGallery.screen:Hide()
        local ui=LycheeUI2:CreateContext({addon="LycheeGallery", reducedMotion=true})
        local host=CreateFrame("Frame",nil,UIParent)
        local fields={}
        local changes,n,limit,repeatValue=0,0,0,false
        local function changed() changes=changes+1 end
        for i=1,16 do
          local field=ui.C.SearchBox(UIParent,190,"Search",changed)
          field:SetPoint("TOPLEFT",18+((i-1)%4)*215,-16-math.floor((i-1)/4)*84)
          fields[i]=field
        end
        local function step()
          n=n+1
          local text=(repeatValue or n%2==0) and "blue" or "red"
          for i=1,16 do fields[i]:SetValue(text) end
          if n>=limit then host:SetScript("OnUpdate",nil) end
        end
        function InputRun(count,same)
          n,limit,changes,repeatValue=0,count,0,same
          host:SetScript("OnUpdate",step)
        end
        function InputResult()
          for _,field in ipairs(fields) do
            assert(field.box:GetText()=="blue" and field.clear:IsShown() and not field.placeholder:IsShown())
          end
          local jobs=ui.Motion:Count()
          collectgarbage("collect");collectgarbage("collect")
          return LycheeUI2.version,n,changes,collectgarbage("count"),jobs
        end
        InputRun(200,false)`)
      s.actions(wait(208))
      const sample=()=>lua('return InputResult()').split(/\s+/).map(Number)
      let initial=sample()[3]
      for (const [mode,frames] of [['prefill',4000],['same',10000],['prefillRepeat',4000]]) {
        lua('InputRun('+frames+','+(mode==='same')+')')
        const begin=cpu(s.result.pid)
        s.actions(wait(frames+8))
        const elapsed=cpu(s.result.pid)-begin
        const [version,n,queries,heap,motion]=sample()
        assert.equal(version,build.loadVersion)
        assert.equal(n,frames)
        assert.equal(motion,0)
        assert.ok(elapsed>=0&&Number.isFinite(heap)&&heap>0)
        if(build.dir===root||mode==='same')assert.equal(queries,0)
        rows.push([round,version,mode,n,16,elapsed,queries,initial,heap,motion].join(','))
        console.log(rows.at(-1))
        initial=heap
      }
      s.status()
    })
  })
}
for(let round=1;round<=rounds;round++){
  for(const build of (round%2?builds:builds.slice().reverse()))trial(build,round)
}
const dir=join(import.meta.dirname,'20105')
mkdirSync(dir,{recursive:true})
writeFileSync(join(dir,'input-native.csv'),rows.join('\n')+'\n')
