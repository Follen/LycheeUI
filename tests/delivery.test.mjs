import { test } from 'node:test'
import assert from 'node:assert/strict'
import { execFileSync, spawnSync } from 'node:child_process'
import { mkdtempSync, readFileSync, readdirSync, realpathSync, rmSync, writeFileSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { dirname,join,resolve } from 'node:path'
import { apiCatalog, apiIndex, checkLinks, checkManuals, readManuals } from '../tools/check-docs.mjs'
import { checkCommands } from '../tools/doc-commands.mjs'
import { hash } from '../tools/delivery.mjs'

const options={encoding:'utf8',windowsHide:true}
function release(cwd,...args) {
  const env={...process.env}
  // This CLI starts its own isolated example tests during a full build.
  delete env.NODE_TEST_CONTEXT
  return spawnSync(process.execPath,['tools/release.mjs',...args],{...options,cwd,env})
}
function ok(result) {
  assert.equal(result.status,0,result.stderr||result.stdout)
  return result.stdout
}
function refused(result,reason) {
  assert.ok(Number.isInteger(result.status) && result.status!==0,result.stdout)
  assert.match(result.stderr,reason)
}
function altered(path,change,verify) {
  const original=readFileSync(path)
  const bad=change(original)
  assert.notDeepEqual(bad,original)
  writeFileSync(path,bad)
  try { verify() } finally { writeFileSync(path,original) }
}

test('delivery preflight stops wrong versions, stale content, damaged runtime and installed Skill drift',t=>{
  const base=realpathSync(tmpdir()),dir=mkdtempSync(join(base,'lychee-delivery-'))
  t.after(()=>{
    assert.equal(dirname(realpathSync(dir)),base)
    assert.equal(realpathSync(dir),dir)
    rmSync(dir,{recursive:true,force:true})
  })
  const cwd=resolve('.')
  const lock=JSON.parse(readFileSync('.lock'))
  const log=ok(release(cwd,'--out',dir,'--all'))
  const lines=text=>text.trim().split(/\r?\n/).map(line=>JSON.parse(line))
  const built=lines(log)
  assert.deepEqual(built.slice(0,-1).map(row=>row.kind),['embed','standalone','sdk','skill'])
  assert.equal(built.at(-1).checked,true)
  assert.ok(built.at(-1).docs.executedCommands>0)
  const files=readdirSync(dir).sort()
  const sku='LycheeUI-'+lock.version
  assert.deepEqual(files,[sku+'.zip',sku+'-embed.zip',sku+'-sdk.zip','lycheeui-addon-'+lock.version+'.zip'].sort())
  for (const name of files.filter(file=>file.includes('-sdk.')||file.startsWith('lycheeui-addon-')))
    execFileSync('tar',['-xf',join(dir,name),'-C',dir],options)
  const sdk=join(dir,'LycheeUI-SDK'),skill=join(dir,'lycheeui-addon')
  const verify=()=>release(sdk,'--out',dir,'--check','--installed-skill',skill)
  const manifest=()=>files.map(path=>hash(readFileSync(join(dir,path))))
  const pristine=manifest()
  const summary=JSON.parse(ok(release(sdk,'--preflight','--installed-skill',skill)))
  assert.equal(summary.checked,true)
  assert.equal(summary.runtimeFiles,lock.runtimeFiles.length)
  assert.equal(summary.installedSkill,9)
  for (const file of files) {
    const folder=file.startsWith('lycheeui-addon-')?'lycheeui-addon':file.endsWith('-sdk.zip')?'LycheeUI-SDK':'LycheeUI'
    const bytes=execFileSync('tar',['-xOf',join(dir,file),folder+'/LICENSE'],{windowsHide:true})
    assert.deepEqual(bytes,readFileSync('LICENSE'),file+' LICENSE')
  }
  altered(join(sdk,'skills/lycheeui-addon/LICENSE'),buf=>buf.subarray(0,75),
    ()=>refused(verify(),/mismatch in skills\/lycheeui-addon\/LICENSE/))
  assert.equal(summary.docs.version,lock.version)
  assert.equal(summary.docs.build,lock.loadVersion)
  assert.deepEqual(lines(ok(verify())),[...built.slice(0,-1),summary])
  refused(release(sdk,'--tag','v'+lock.version),/--tag requires --freeze/)
  altered(join(sdk,'.lock'),buf=>{
    const manifest=JSON.parse(buf)
    return Buffer.from(JSON.stringify({...manifest,tag:'v0.0.1'}))
  },()=>refused(verify(),/tag does not match frozen runtime/))
  for(const page of ['README.md','README.en.md']) {
    altered(join(sdk,page),buf=>Buffer.from(buf.toString().replace('SHA256SUMS.txt)','missing.txt)')),()=>{
      refused(verify(),/mismatch in README/)
      assert.deepEqual(manifest(),pristine)
    })
  }
  // Leave user-only files untouched. The SDK contains exactly the canonical copy.
  writeFileSync(join(skill,'personal-notes.txt'),'local')
  const badVersion=bytes=>Buffer.from(bytes.toString().replace(lock.version,'0.0.1'))
  for(const [path,reason] of [
    ['tools/package.json',/mismatch in tools\/package\.json/],
    ['tools/package-lock.json',/mismatch in tools\/package-lock\.json/],
    ['README.en.md',/mismatch in README\.en\.md/],
    ['docs/compiler.md',/mismatch in docs\/compiler\.md/],
    ['skills/lycheeui-addon/SKILL.md',/mismatch in skills\/lycheeui-addon\/SKILL\.md/],
    ['skills/lycheeui-addon/references/compiler.md',/mismatch in .*references\/compiler\.md/],
    ['LycheeUI.toc',/AssertionError/],
  ]) {
    altered(join(sdk,path),badVersion,()=>{
      refused(release(sdk,'--out',dir,'--all'),reason)
      assert.deepEqual(manifest(),pristine,path+' overwrote an archive')
    })
  }
  altered(join(sdk,'LycheeUI.toc'),b=>Buffer.from(b.toString().replace('120107','120106')),()=>{
    refused(release(sdk,'--all','--out',dir),/mismatch in LycheeUI\.toc/)
    assert.deepEqual(manifest(),pristine)
  })
  const change=b=>Buffer.concat([b,Buffer.from('\n-- changed\n')])
  altered(join(sdk,'Runtime/Core/Core.lua'),change,()=>refused(verify(),/Runtime\/Core\/Core\.lua/))
  altered(join(skill,'references/authoring.md'),change,()=>refused(verify(),/Installed Skill differs.*authoring/))
  for (const item of ['docs/api-index.md','docs/layers.md','skills/lycheeui-addon/assets/Main.lua','tools/scan.mjs']) {
    altered(join(sdk,item),b=>Buffer.concat([b,Buffer.from('\n')]),()=>{
      const result=release(sdk,'--preflight')
      refused(result,/Unpacked SDK differs at/)
      assert.ok(result.stderr.includes(item))
      refused(release(sdk,'--all','--out',dir),/Unpacked SDK differs at/)
      assert.deepEqual(manifest(),pristine)
    })
  }
  altered(join(sdk,'SDK-MANIFEST.json'),badVersion,()=>refused(verify(),/differs at SDK-MANIFEST/))
  for(const name of files) {
    altered(join(dir,name),buf=>buf.subarray(0,-8),()=>{
      const result=verify()
      refused(result,/Stale or modified delivery archive/)
      assert.ok(result.stderr.includes(name))
    })
  }
  assert.equal(readFileSync(join(skill,'personal-notes.txt'),'utf8'),'local')
  assert.deepEqual(manifest(),pristine)
  ok(verify())
})

test('manual checks reject broken anchors, invalid commands, missing options and language drift',()=>{
  const pages=readManuals(),catalog=apiCatalog()
  const injected=(file,text)=>new Map(pages).set(file,pages.get(file)+'\n'+text+'\n')
  assert.throws(()=>checkLinks(injected('README.md','[broken](docs/compiler.md#wrong-here)')),/Broken local links/)
  assert.throws(()=>checkLinks(injected('README.md','[case](docs/Compiler.md)')),/Broken local links/)
  assert.throws(()=>checkCommands(injected('docs/compiler.md','`node tools/agent.mts nonexistent Button`')),/unknown query/)
  assert.throws(()=>checkCommands(injected('README.md','`node tools/build.mjs examples/StudioKit --mode broken`')),/broken/)
  assert.throws(()=>checkManuals(injected('README.en.md','`C.Choice`'),catalog),/bilingual C references/)
  assert.throws(()=>checkManuals(injected('API.md','`C.DoesNotExist()`'),catalog),/unknown constructor/)
  assert.throws(()=>checkCommands(injected('API.md','`node tools/build.mjs Example --mdoe auto`')),/--mdoe/)
  assert.throws(()=>checkCommands(injected('API.md','`node tools/release.mjs --check --freeze`')),/one release target/)
  assert.throws(()=>checkCommands(injected('API.md','`node tools/release.mjs --sdk --skill`')),/one release target/)
  assert.throws(()=>checkCommands(injected('API.md','`node tool/build.mjs Demo`')),/missing script/)
  assert.throws(()=>checkCommands(injected('API.md','`node tools/build.mjs Demo --out dist/bad.toc`')),/invalid ZIP path/)
  const example=code=>checkManuals(injected('API.md','```lua\n'+code+'\n```'),catalog)
  assert.throws(()=>example('C.Button(p,"x",90,nil,{typo=1})'),/unknown option typo/)
  assert.throws(()=>example('C.Button(p,"x",90,nil,{variant="missing"})'),/invalid variant value/)
  assert.throws(()=>example('C.Button(p,"x",90,nil,{["variant"]="pri".."mer"})'),/invalid variant value/)
  assert.throws(()=>example('ui.SetTokens({})'),/unknown method or wrong/)
  assert.throws(()=>example('ui:SetTokens({},true)'),/too many arguments/)
  assert.throws(()=>checkManuals(injected('API.md','`ctx:SetMissing`'),catalog),/unknown method ui:SetMissing/)
  assert.throws(()=>checkManuals(injected('README.md','`ui:CreateTimerSet`'),catalog),/bilingual method references/)
  const ref='skills/lycheeui-addon/references/english.md'
  assert.throws(()=>checkManuals(new Map(pages).set(ref,pages.get(ref).replaceAll('--installed-skill','--different')),catalog),/Skill coverage missing/)
  const factory=catalog.members.find(m=>m.name==='ActionSlot')
  const old=factory.arguments
  factory.arguments='wrong, arguments'
  assert.throws(()=>apiIndex(catalog),/ActionSlot parameters/)
  factory.arguments=old
  factory.options=factory.options.filter(x=>x.key!=='size')
  assert.throws(()=>apiIndex(catalog),/ActionSlot uses undocumented option size/)
})
