import { test } from 'node:test'
import assert from 'node:assert/strict'
import { execFileSync } from 'node:child_process'
import { createHash } from 'node:crypto'
import { join, relative, resolve } from 'node:path'
import { mkdtempSync, mkdirSync, readdirSync, readFileSync, rmSync, existsSync, writeFileSync, copyFileSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { buildAddon } from '../tools/build.mjs'
import { compile, generate, inspectAddon } from '../tools/compile.mjs'
import { runtimeFiles } from '../tools/package.mjs'

const demo = 'examples/LycheeDemo'
const read = f => readFileSync(f, 'utf8')
const hash = f => createHash('sha256').update(readFileSync(f)).digest('hex')
const run = (exe, args) => execFileSync(exe, args, { encoding: 'utf8', windowsHide: true })
const lua = (...args) => run(process.env.LUA51 || 'lua', args)
function temp(t) {
  const dir = mkdtempSync(join(tmpdir(), 'lychee-check-'))
  t.after(() => {
    assert.match(relative(resolve(tmpdir()), resolve(dir)), /^lychee-check-[a-zA-Z0-9]+$/)
    rmSync(dir, { recursive: true, force: true })
  })
  return dir
}

function extract(zip, dest) {
  mkdirSync(dest, { recursive: true })
  run('tar', ['-xf', zip, '-C', dest])
}

test('the starter preserves the MIT notice without assigning a license to the host addon', t => {
  const dir = temp(t)
  const make = (name, ...args) => {
    const path = join(dir, name)
    run(process.execPath, ['skills/lycheeui-addon/scripts/new-addon.mjs', path, '--interface', '120107', ...args])
    assert.ok(!existsSync(join(path, 'LICENSE')))
    return path
  }
  const linked = make('Linked', '--standalone')
  assert.equal(read(join(linked, 'LICENSE-LycheeUI.txt')), read('LICENSE'))
  const embedded = make('Embedded', '--library', '.')
  assert.ok(!existsSync(join(embedded, 'LICENSE-LycheeUI.txt')))
  assert.equal(hash(join(embedded, 'Libs/LycheeUI/LICENSE')), hash('LICENSE'))
  writeFileSync(join(embedded, 'LICENSE'), 'Host license')
  const out = join(dir, 'host.zip')
  buildAddon(embedded, { out, mode: 'auto', strict: true })
  assert.equal(run('tar', ['-xOf', out, 'Embedded/LICENSE']), 'Host license')
  assert.equal(run('tar', ['-xOf', out, 'Embedded/Libs/LycheeUI/LICENSE']), read('LICENSE'))
})

test('extracted SDK compiles the documented style and atlas examples without local dependencies', t => {
  const dir = temp(t)
  const { library, version } = JSON.parse(read('.lock'))
  run(process.execPath, ['tools/release.mjs', '--sdk', '--out', dir])
  const name = library + '-' + version + '-sdk.zip'
  assert.deepEqual(readdirSync(dir), [name])
  extract(join(dir, name), dir)
  const cwd = join(dir, library + '-SDK')
  const node = (...args) => execFileSync(process.execPath, args, { cwd, encoding: 'utf8', windowsHide: true })
  assert.ok(!existsSync(join(cwd, 'tools/node_modules')))
  assert.ok(!existsSync(join(cwd, 'dist')))
  assert.ok(existsSync(join(cwd, 'docs/compiler.md')))
  node('tests/verify_snapshot.mjs', '.')
  assert.equal(JSON.parse(node('tools/agent.mts', 'check', demo, '--strict')).ok, true)
  const styles = JSON.parse(node('tools/build.mjs', demo, '--mode', 'static', '--strict'))
  assert.equal(styles.compiled, 6)
  const skin = JSON.parse(node('tools/build.mjs', 'examples/StudioKit', '--mode', 'auto', '--strict'))
  assert.equal(skin.compiled, 0)
  assert.equal(skin.materials.compiled, true)
  assert.equal(skin.materials.atlas.images, 9)
  for (const [addon, file] of [['LycheeDemo', 'Styles.lua'], ['StudioKit', 'Materials.tga']]) {
    const entries = run('tar', ['-tf', join(cwd, 'dist', addon + '.zip')]).split(/\r?\n/)
    assert.ok(entries.includes(addon + '/Generated/' + file))
    assert.ok(!entries.some(path => path.includes('/tools/') || path.includes('/tests/')))
  }
})

test('unmodified source, optional compilation, deterministic full zip and shared-engine isolation', t => {
  const dir = temp(t)
  const state = () => readdirSync(demo, { recursive: true, withFileTypes: true }).filter(e => e.isFile())
    .map(e => [e.name, hash(join(e.parentPath, e.name))])
  const before = state()
  assert.match(lua('tests/fixtures/consumer.lua', 'source'), /passed/)
  const zip = join(dir, 'a.zip')
  const result = buildAddon(demo, { out: zip, mode: 'static', strict: true })
  assert.equal(result.uses, 4)
  assert.equal(result.compiled, 6)
  assert.ok(result.pooled > 0)
  assert.equal(result.diagnostics[0].kind, 'dynamic')
  const checksum = hash(zip)
  buildAddon(demo, { out: zip, mode: 'static' })
  assert.equal(hash(zip), checksum)
  extract(zip, dir)
  const first = join(dir, 'LycheeDemo')
  for (const file of [...runtimeFiles(), 'LICENSE']) assert.equal(hash(file), hash(join(first, 'Libs/LycheeUI', file)))
  const manifest = read(join(first, 'LycheeDemo.toc')).replaceAll('\\', '/')
  assert.match(manifest, /embeds\.xml\r?\nGenerated\/Styles\.lua\r?\nMain\.lua/)
  for (const file of ['Main.lua', 'Views/Controls.lua']) assert.equal(hash(join(first, file)), hash(join(demo, file)))
  assert.ok(!existsSync(join(first, 'Libs/LycheeUI/tools')))
  const second = join(dir, 'src/SecondDemo')
  mkdirSync(join(second, 'Views'), { recursive: true })
  copyFileSync(join(demo, 'Views/Controls.lua'), join(second, 'Views/Controls.lua'))
  writeFileSync(join(second, 'Main.lua'), read(join(demo, 'Main.lua')).replace('h-36', 'h-40'))
  writeFileSync(join(second, 'SecondDemo.toc'), '## Dependencies: Alpha, LycheeUI, Beta\n## RequiredDeps: LycheeUI\n' + read(join(demo, 'LycheeDemo.toc')).replace('Main.lua', 'Libs\\LycheeUI\\embeds.xml\nMain.lua'))
  buildAddon(second, { out: zip, mode: 'static' })
  extract(zip, dir)
  assert.match(read(join(dir,'SecondDemo','SecondDemo.toc')), /^## Dependencies: Alpha, Beta\n(?!## RequiredDeps)/)
  assert.match(lua('tests/fixtures/consumer.lua', first, 'static', join(dir, 'SecondDemo')), /passed/)
  const direct = buildAddon(demo, { out: zip, mode: 'dynamic' })
  assert.equal(direct.compiled, 0)
  extract(zip, join(dir, 'direct'))
  const dynamic = join(dir, 'direct/LycheeDemo')
  assert.equal(hash(join(dynamic, 'Libs/LycheeUI/LICENSE')), hash('LICENSE'))
  assert.match(lua('tests/fixtures/consumer.lua', dynamic, 'dynamic'), /passed/)
  assert.ok(!existsSync(join(dynamic, 'Generated/Styles.lua')))
  assert.deepEqual(state(), before)
})

test('an explicit embed must run before addon context creation, including nested XML loaders', t => {
  const dir = temp(t), src = join(dir, 'Sample'), out = join(dir, 'demo.zip')
  mkdirSync(join(src, 'Pages'), { recursive: true })
  const toc = join(src, 'Sample.toc'), loader = join(src, 'Pages/Start.xml')
  const main = 'local addon,ns=...\nlocal L=assert(ns.LycheeUI)\nlocal ui=L:CreateContext({addon=addon})\nreturn {classes="w-100"}'
  writeFileSync(join(src, 'Main.lua'), main)
  const build = () => buildAddon(src, { out, mode:'static', strict:true })
  writeFileSync(toc, 'Main.lua\nLibs/LycheeUI/embeds.xml\n')
  assert.throws(build, /Main\.lua:3.*before.*LycheeUI/)
  writeFileSync(toc, 'Pages/Start.xml\n')
  const lib = '<Include file="../Libs/LycheeUI/embeds.xml"/>'
  const view = '<Script file="../Main.lua"/>'
  writeFileSync(loader, '<Ui>'+view+lib+'</Ui>')
  assert.throws(build, /Main\.lua:3.*before.*LycheeUI/)
  writeFileSync(loader, '<Ui>'+lib+'<Script file="../Generated/Styles.lua"/>'+view+'</Ui>')
  assert.throws(build, /build-only style entry/)
  writeFileSync(join(src, 'Config.lua'), 'local L=ns.LycheeUI\nfunction ns.later() return L:CreateContext({}) end')
  writeFileSync(loader, '<Ui><Script file="../Config.lua"/>'+lib+view+'</Ui>')
  assert.equal(build().compiled, 1)
  writeFileSync(join(src, 'Config.lua'), '-- LycheeUI\nlocal other=Elsewhere:CreateContext({})')
  assert.equal(build().compiled, 1)
})

test('only the referenced XML gets wired, in multiple TOCs, with clean rebuild and no old artifacts', t => {
  const dir = temp(t), src = join(dir, 'Sample'), out = join(dir, 'demo.zip')
  mkdirSync(join(src, 'Libs'), { recursive: true })
  for (const toc of ['Sample.toc', 'Sample_Mainline.toc']) writeFileSync(join(src, toc), '## Version: 1\r\nLibs/All.xml\r\nPage.lua\r\n')
  const xml = '<Ui><!-- <Include file="LycheeUI/embeds.xml"/> --><Include file="LycheeUI/embeds.xml"/><Script file="Init.lua"/></Ui>'
  writeFileSync(join(src, 'Libs/All.xml'), xml)
  writeFileSync(join(src, 'Libs/Init.lua'), 'local o={classes="vendor"}')
  writeFileSync(join(src, 'Page.lua'), 'return {classes="w-105 bg-card", fallback={classes="w-105 bg-card"}}')
  writeFileSync(join(src, 'image.tga'), 'data')
  writeFileSync(join(src, 'lycheeui.json'), '{"utilities":{"optional":"w-8"}}')
  writeFileSync(join(src, '.env'), 'do not ship')
  const pack = dest => {
    const result = buildAddon(src, { out, mode: 'static', strict: true })
    extract(out, join(dir, dest))
    return result
  }
  const result = pack('v1')
  assert.equal(result.uses, 2)
  assert.equal(result.compiled, 1)
  const built = join(dir, 'v1/Sample')
  const updated = read(join(built, 'Libs/All.xml')).replaceAll('\\', '/')
  assert.match(updated, /embeds\.xml"\/>\n<Script file="Generated\/Styles\.lua"\/><Script file="Init\.lua"/)
  assert.equal(updated.match(/Styles.lua/g).length, 1)
  assert.equal(read(join(src, 'Libs/All.xml')), xml)
  assert.equal(read(join(built, 'image.tga')), 'data')
  assert.ok(!existsSync(join(built, '.env')) && !existsSync(join(built, 'lycheeui.json')))
  const sheet = read(join(built, 'Libs/Generated/Styles.lua'))
  assert.ok(sheet.includes('w-105') && !sheet.includes('optional'))
  writeFileSync(join(src, 'Page.lua'), 'return {classes="w-106 bg-card"}')
  pack('v2')
  const fresh = read(join(dir, 'v2/Sample/Libs/Generated/Styles.lua'))
  assert.ok(!fresh.includes('w-105') && fresh.includes('w-106'))
  writeFileSync(join(src, 'Page.lua'), 'return {classes="this-is-new"}')
  assert.throws(() => pack('bad'), /Page.lua:1:9.*unknown utility/)
  assert.throws(() => buildAddon(src, { out: join(src, 'out.zip') }), /outside/)
})

test('aliases, invalid input, nested conflict reporting, dynamic and hot diagnostics stay separate', t => {
  const dir = temp(t)
  writeFileSync(join(dir, 'UI.lua'), `local cfg = {
  utilities = { badge = "bg-$tag", small="w-48" },
  themeDefaults = { tag={.23,.25,.64,1}, limit=74 },
  classes = "badge small w-$limit hover:w-96 hover:w-100",
  another={classes="focus:bad"},
}
frame:SetScript('OnUpdate',function() C.Classes(b,"w-"..i) end)`)
  const { config, diagnostics, rules } = inspectAddon(dir, true)
  assert.deepEqual(config.themeDefaults.tag, [.23, .25, .64, 1])
  assert.equal(config.utilities.badge, 'bg-$tag')
  assert.equal(rules.get('badge').base.surface.color, 'tag')
  assert.deepEqual(diagnostics.map(d => d.kind), ['conflict', 'conflict', 'invalid', 'hot', 'dynamic'])
  assert.match(diagnostics[1].message, /hover\.root\.width/)
  writeFileSync(join(dir, 'Else.lua'), `return {utilities = {badge="bg-content"}}`)
  const other = inspectAddon(dir)
  assert.equal(other.config.utilities.badge, undefined)
})

test('escaping, sorted output and shared subtrees preserve the Lua compiler results', t => {
  const dir = temp(t)
  const config = { utilities: { 'mark"': 'bg-danger' } }
  const keys = ['w-12\t bg-card', 'w-14\nbg-card', 'mark"', 'selected:hover:bg-card hover:selected:bg-danger', '@sm:group-hover/g:bg-accent']
  const a = compile(keys, config)
  const rules = new Map([...a.entries].map(([k, row]) => [k, row.rule]))
  const result = generate({ ...a, rules, config })
  assert.ok(result.pooled >= 1)
  const file = join(dir, 'verify.lua')
  writeFileSync(file, `local L={StyleABI=1}
function L:RegisterCompiledStyles(addon,abi,rules,aliases,predicates)
 assert(predicates["selected:hover"][2].state=="hover")
 assert(predicates["group-hover/g"][1].group=="g")
 assert(addon=="x" and abi==1)
 assert(rules["w-12\\t bg-card"].base.surface==rules["w-14\\nbg-card"].base.surface)
 assert(rules['mark"'].base.surface.color=="danger")
 assert(aliases['mark"']=="bg-danger")
 print("verified")
end
local function load(...)
${result.source}
end
load("x",{LycheeUI=L})`)
  assert.match(lua(file), /verified/)
})

test('state backgrounds work on targets with no separate hover layer', () => {
  const keys = ['hover:bg-accent', 'pressed:bg-surface', 'selected:hover:bg-selected-hover', '@sm:pressed:bg-selected']
  const targets = new Set(['Button', 'Check', 'Checkbox', 'Edit', 'Field', 'Surface', 'Icon'])
  const { entries } = compile(keys, {}, new Map(keys.map(key => [key, targets])))
  for (const key of keys) {
    const row = entries.get(key)
    assert.equal(row.error, undefined)
    assert.deepEqual(Object.keys(row.invalidTargets), ['Icon'], key)
  }
})

test('scalar templates expand once for each visited class and preserve all other entries', t => {
  const dir = temp(t)
  const keys = Array.from({ length: 40 }, (_, i) => 'w-' + (i+80) + ' h-32 rounded-md hover:bg-tint')
  keys.push('opacity-75','selected:bg-card', 'bg-[#987654]', 'w-130 h-56 rounded-md hover:bg-tint')
  const config = { utilities: {} }
  const compiler = compile(keys,config)
  const rules = new Map([...compiler.entries].map(([key, result]) => [key,result.rule]))
  const { source } = generate({ ...compiler,rules,config })
  const verify = join(dir,'scalar.lua')
  writeFileSync(verify,`local L={StyleABI=1}
function L:RegisterCompiledStyles(_,_,r)
 local function fetch(i)
  local id="w-"..i.." h-32 rounded-md hover:bg-tint"
  local row=r[id]
  assert(row==r[id] and row.base.root.width==i and row.base.root.height==32)
  assert(row.base.root.radius=="compactRadius" and row.states.hover.surface.color=="brand")
 end
 assert(getmetatable(r) and not r.missing and r["opacity-75"].base.root.alpha==.75)
 assert(r["w-130 h-56 rounded-md hover:bg-tint"].base.root.height==56)
 fetch(88);fetch(88)
 for i=119,80,-1 do fetch(i) end
 assert(not getmetatable(r) and not r.missing)
 fetch(89)
 print("passed")
end
local function init(...)
${source}
end
init("Demo",{LycheeUI=L})`)
  assert.match(lua(verify),/passed/)
})

test('auto counts distinct static classes, including duplicates only once', t => {
  const dir = temp(t)
  const addon = join(dir, 'AutoDemo')
  mkdirSync(addon)
  writeFileSync(join(addon, 'AutoDemo.toc'), '## Interface: 120107\nMain.lua\n')
  for (const keys of [31, 32, 1]) {
    const rows = Array.from({length: 96}, (_, i) => '{classes="w-' + (96 + i % keys) + '"}')
    writeFileSync(join(addon, 'Main.lua'), 'local rows={' + rows.join(',') + '}\n')
    const result = buildAddon(addon, { out: join(dir, 'auto.zip'), strict: true })
    assert.equal(result.keys, keys)
    assert.equal(result.compiled, keys >= 32 ? keys : 0)
  }
})

test('computed aliases and tokens stay dynamic, strict checks still flag the independent words',t=>{
  const work=temp(t),src=join(work,'ThemeLab')
  mkdirSync(src)
  writeFileSync(join(src,'ThemeLab.toc'),'## Interface: 120107\nMain.lua\n')
  const input=`local addon,ns=...
local L=ns.LycheeUI
local ui=L:CreateContext({addon=addon,styleStats=true,reducedMotion=true,
 utilities={notice=ns.loud and "bg-accent" or "bg-card", combined="notice h-40"},
 themeDefaults={cutoff=(function(n) return n+4 end)(ns.loud and 128 or 76)}})
local b=ui.C.Button(UIParent,"Test",92,nil,{classes="combined w-$cutoff"})
assert(b:GetWidth()==(ns.loud and 132 or 80))
assert(b.fill.color==(ns.loud and ui.Theme.primary or ui.Theme.surfaceLow))
local plain=ui.C.Button(UIParent,"simple",112,nil,{classes="h-32 bg-card"})
assert(plain:GetHeight()==32)
`
  const main=join(src,'Main.lua')
  writeFileSync(main,input)
  const result=inspectAddon(src,true)
  assert.deepEqual(result.diagnostics.map(d=>d.kind),['dynamic'])
  assert.ok(!result.rules.has('combined w-$cutoff'))
  assert.ok(result.rules.has('h-32 bg-card'))
  for(const mode of ['dynamic','auto','static']){
    const out=join(work,mode+'.zip'),root=join(work,mode)
    const r=buildAddon(src,{strict:true,mode,out})
    assert.ok(r.diagnostics.every(d=>d.kind==='dynamic'))
    extract(out,root)
    const dir=join(root,'ThemeLab')
    assert.equal(read(join(dir,'Main.lua')),input)
    const verify=join(root,'verify.lua')
    writeFileSync(verify,`local S=dofile("tests/stubs.lua");S.Install()
local dir=arg[1].."/"
for _,loud in ipairs({false,true}) do
 local ns={loud=loud}
 dofile("tests/load.lua")("ThemeLab",ns,dir.."Libs/LycheeUI/")
 if ${r.compiled>0} then assert(loadfile(dir.."Generated/Styles.lua"))("ThemeLab",ns) end
 assert(loadfile(dir.."Main.lua"))("ThemeLab",ns)
end`)
    lua(verify,dir)
  }
  for(const [name,why] of [['missing-utility',/unknown utility/],['w-12 w-24',/overrides/]]){
    writeFileSync(main,input.replace('combined w-$cutoff','combined w-$cutoff '+name))
    assert.throws(()=>buildAddon(src,{mode:'static',strict:true,out:join(work,'bad.zip')}),why)
  }
  // An unused alias can still be invoked through a computed expression in Lua.
  // Validate its literal words even when the scanner cannot see the call.
  for (const body of ['notice misspelled-unused','combined misspelled-unused','w-$cutoff misspelled-unused']) {
    writeFileSync(main,input.replace('combined="notice h-40"','combined="notice h-40", unused="'+body+'"'))
    const invalid=inspectAddon(src,true).diagnostics.filter(d=>d.kind==='invalid')
    assert.deepEqual(invalid.map(d=>d.value),['unused'])
    assert.match(invalid[0].message,/misspelled-unused/)
    assert.throws(()=>buildAddon(src,{mode:'static',strict:true,out:join(work,'bad.zip')}),/misspelled-unused/)
  }
  writeFileSync(main,input)
  writeFileSync(join(src,'lycheeui.json'),JSON.stringify({utilities:{notice:'bg-card'},themeDefaults:{cutoff:80}}))
  assert.deepEqual(inspectAddon(src,true).diagnostics,[])
})

test('large multi-axis style families retain visible and recent entries, and release cold layouts',t=>{
  const dir=temp(t)
  const keys=Array.from({length:768},(_,i)=>'w-'+(80+i%96)+' h-'+(32+Math.floor(i/96))+' hover:bg-accent')
  keys.push('opacity-75','selected:bg-card')
  const config={utilities:{}},compiler=compile(keys,config)
  const rules=new Map([...compiler.entries].map(([key,result])=>[key,result.rule]))
  const out=generate({...compiler,rules,config})
  const check=join(dir,'multi.lua')
  writeFileSync(check,`local L={StyleABI=1}
function L:RegisterCompiledStyles(_,_,r)
 local function key(i) return "w-"..(80+i%96).." h-"..(32+math.floor(i/96)).." hover:bg-accent" end
 local live=r[key(0)]
 for i=0,767 do
  local entry=r[key(i)]
  assert(entry==r[key(i)])
  assert(entry.base.root.width==80+i%96 and entry.base.root.height==32+math.floor(i/96))
 end
 collectgarbage("collect");collectgarbage("collect")
 assert(rawget(r,key(0))==live)
 assert(rawget(r,key(1))==nil and rawget(r,key(767)))
 assert(r[key(1)].base.root.width==81 and r[key(1)].base.root.height==32)
 assert(r["opacity-75"].base.root.alpha==.75 and not r.missing)
end
local function init(...)
${out.source}
end
init("Demo",{LycheeUI=L})`)
  lua(check)
})
