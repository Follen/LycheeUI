// Isolate the equal-string return path on one set of native boxes in one
// emulator process. Both setters must return before any native write.
import {stage,session,wait,root} from '../../tools/emulator.mjs'
import {execFileSync} from 'node:child_process'
import {readFileSync,writeFileSync,mkdirSync} from 'node:fs'
import {join,resolve} from 'node:path'
import assert from 'node:assert/strict'

const old=resolve(process.argv[2]??'dist/before-20104/LycheeUI')
for(const dir of [old,root])execFileSync(process.execPath,['tests/verify_snapshot.mjs',dir],{cwd:root,windowsHide:true})
assert.equal(JSON.parse(readFileSync(join(old,'.lock'))).loadVersion,20104)
const source=readFileSync(join(old,'Runtime/Widgets/Widgets.lua'),'utf8')
const previous=source.match(/local function SetSearch\(self,value\)[\s\S]*?\nend\n/)?.[0]
assert.ok(previous?.includes('if value==self.box:GetText() then return false end'))
const cpu=pid=>Number(execFileSync('pwsh',['-NoLogo','-NoProfile','-NonInteractive','-Command',
  '(Get-Process -Id '+Number(pid)+').TotalProcessorTime.Ticks'],{windowsHide:true,encoding:'utf8'}).trim())/10000
const rows=['round,setter,iterations,cpu_ms,writes,queries']
stage('examples/LycheeGallery',addon=>session(addon,{viewport:'640x300'},s=>{
  s.lua(`LycheeGallery.screen:Hide()
    assert(LycheeUI2.version==20105)
    ${previous}
    local ui=LycheeUI2:CreateContext({addon="LycheeGallery",reducedMotion=true})
    local frame=CreateFrame("Frame",nil,UIParent)
    local fields={}
    local queries,writes,n=0,0,0
    local function fail() writes=writes+1;error("unexpected write") end
    for i=1,16 do
      local f=ui.C.SearchBox(UIParent,150,"Search",function() queries=queries+1 end)
      f:SetPoint("TOPLEFT",160*((i-1)%4),-65*math.floor((i-1)/4))
      f:SetValue("blue")
      f.box.SetText=fail
      fields[i]=f
    end
    local methods={[20104]=SetSearch,[20105]=fields[1].SetValue}
    local function step()
      n=n+1
      for j=1,12 do for i=1,16 do fields[i]:SetValue("blue") end end
      if n==6000 then frame:SetScript("OnUpdate",nil) end
    end
    function StartEqual(build)
      for i=1,16 do fields[i].SetValue=methods[build] end
      n=0
      frame:SetScript("OnUpdate",step)
    end
    function EqualResult() return n*16*12,writes,queries end`)
  s.actions(wait(16))
  for(let round=1;round<=10;round++)for(const build of round%2?[20104,20105]:[20105,20104]){
    s.lua('StartEqual('+build+')')
    const begin=cpu(s.result.pid)
    s.actions(wait(6002))
    const elapsed=cpu(s.result.pid)-begin
    const [n,writes,queries]=String(s.lua('return EqualResult()')).trim().split(/\s+/).map(Number)
    assert.deepEqual([n,writes,queries],[1152000,0,0])
    rows.push([round,build,n,elapsed,writes,queries].join(','))
    console.log(rows.at(-1))
  }
  s.status()
}))
const dir=join(import.meta.dirname,'20105')
mkdirSync(dir,{recursive:true})
writeFileSync(join(dir,'input-same.csv'),rows.join('\n')+'\n')
