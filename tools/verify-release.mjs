import { execFileSync } from 'node:child_process'
import { createHash } from 'node:crypto'
import { existsSync, mkdtempSync, mkdirSync, readFileSync, readdirSync, realpathSync, rmSync, writeFileSync } from 'node:fs'
import { dirname, join } from 'node:path'
import { tmpdir } from 'node:os'
import { parseArgs } from 'node:util'
import assert from 'node:assert/strict'
import { clientTargets, hash } from './delivery.mjs'
import { saveZip, zip } from './package.mjs'
import { root, session, lychee, wait, move, mouse } from './emulator.mjs'

const { values } = parseArgs({ options: { clients: { type: 'boolean' }, emulator: { type: 'boolean' }, bundle: { type: 'boolean' } } })
const dist = join(root, 'dist')
const lock = JSON.parse(readFileSync(join(root, '.lock')))
const name = 'LycheeUI-' + lock.version
const probes = 'dist/visuals/emulator-' + lock.loadVersion + '/probes/'
const execute = (app, args) => execFileSync(app, args, { cwd: root, encoding: 'utf8', windowsHide: true }).trim()
const lua = (...args) => execute(process.env.LUA51 || 'lua', args)
const sha = path => createHash('sha256').update(readFileSync(path)).digest('hex')
const report = { version: lock.version, loadVersion: lock.loadVersion, packages: {}, upgrades: [] }
const temp = realpathSync(tmpdir())
const work = mkdtempSync(join(temp, 'lychee-release-'))

// Bundle exactly the five checked downloads. Each checksum list covers the
// other files in its own directory, so it also works after offline extraction.
function bundle() {
  const packages = [name+'.zip',name+'-embed.zip',name+'-sdk.zip',
    'lycheeui-addon-'+lock.version+'.zip','LycheeGallery.zip']
  const downloads = new Map(packages.sort().map(file=>[file,readFileSync(join(dist,file))]))
  downloads.set('LICENSE', readFileSync(join(root,'LICENSE')))
  const sums = files => Buffer.from([...files].map(([file,bytes])=>hash(bytes)+'  '+file+'\n').join(''))
  const content = new Map(downloads)
  content.set('SHA256SUMS.txt',sums(content))
  const archive = name+'-bundle.zip'
  const bytes = zip(content,name)
  const staged = join(work,archive)
  saveZip(staged,bytes)
  execute('tar',['-xf',staged,'-C',work])
  const dir=join(work,name)
  assert.deepEqual(readdirSync(dir).sort(),[...content.keys()].sort())
  for (const [file,expected] of content) assert.equal(sha(join(dir,file)),hash(expected),file)
  downloads.set(archive,bytes)
  downloads.set('SHA256SUMS.txt',sums(downloads))
  saveZip(join(dist,archive),bytes)
  for (const file of ['LICENSE','SHA256SUMS.txt']) writeFileSync(join(dist,file),downloads.get(file))
  report.releaseFiles = Object.fromEntries([...downloads].map(([file,data])=>[file,hash(data)]))
  console.log('Verified release bundle and',downloads.size,'downloads')
}

function unpack(id, file, addon) {
  const zip = join(dist, file + '.zip')
  const dir = join(work, id)
  mkdirSync(dir)
  execute('tar', ['-xf', zip, '-C', dir])
  assert.deepEqual(readdirSync(dir), [addon])
  const home = join(dir, addon)
  const engine = addon === 'LycheeUI' ? home : join(home, 'Libs', 'LycheeUI')
  const entries = readdirSync(engine, { recursive: true, withFileTypes: true })
  const files = entries.filter(f => f.isFile()).length
  assert.equal(files, lock.runtimeFiles.length + 1 + (id === 'standalone' ? 2 : 0))
  assert.equal(sha(join(engine, 'LICENSE')), sha(join(root, 'LICENSE')), id + '/LICENSE')
  for (const { path, sha256 } of lock.runtimeFiles) assert.equal(sha(join(engine, path)), sha256, id + '/' + path)
  report.packages[id] = { file:file + '.zip', sha256:sha(zip), runtimeFiles:lock.runtimeFiles.length }
  return home
}

function validate(addon, product, version) {
  const result = lychee('source', 'validate', '--addon', addon, '--product', product, '--interface', version)
  assert.equal(result.product, product)
  assert.equal(result.issues?.length || 0, 0, JSON.stringify(result.issues))
  const diagnostics = result.diagnostics || []
  const files = result.closure.files.length
  assert.ok(files >= 29)
  if (addon.endsWith('LycheeUI')) assert.deepEqual(diagnostics, [])
  return { product, interface:version, snapshot:result.commit, manifest:result.manifest, files, issues:0,
    diagnostics, unresolved:result.unresolved?.length || 0 }
}

function demo(addon, id) {
  return session(addon,{},s=>{
    s.actions(wait(20))
    const state = {}
    const find = 'local p,b,c,x; for _,v in ipairs({UIParent:GetChildren()}) do ' +
      'if v:GetHeight()==108 then for _,w in ipairs({v:GetChildren()}) do ' +
      'if w.label and w.label.GetText then local label=w.label:GetText(); ' +
      'if label=="Select" then p,b=v,w elseif label=="Color" then c=w elseif w.label:GetText()=="×" then x=w end end end end end; ' +
      'assert(p and b and c and x,"missing sample controls"); '
    const evaluate = code => String(s.lua(find + code)).trim()
    const check = test => assert.equal(evaluate('return ('+test+') and 1 or 0'), '1', test)
    const snap = key => { state[key] = s.capture(probes+'demo-'+id+'-'+key+'.png') }
    function click(target) {
      const xy = evaluate('local t='+target+';local x,y=t:GetCenter();return x,UIParent:GetHeight()-y').split(/\s+/).map(Number)
      assert.equal(xy.length,2)
      s.actions(move(...xy),wait(12),mouse('down',...xy),wait(10),mouse('up',...xy),move(12,12),wait(22))
    }
    check('LycheeUI2.version=='+lock.loadVersion+' and b:GetWidth()==160 and c:GetWidth()==104')
    snap('ready')
    click('b')
    check('b.active and not b._selectionDot and b.fill.color[3]==.70')
    snap('selected')
    click('c')
    check('b.active and b.fill.color[3]==1')
    snap('blue')
    evaluate('p:SetWidth(300)')
    s.actions(wait(18))
    check('b:GetWidth()==118 and c:GetWidth()==80 and x:GetLeft()-c:GetRight()>=8')
    snap('compact')
    click('c')
    check('b.fill.color[3]==.7')
    click('x')
    check('not p:IsShown()')
    s.status()
    return state
  })
}

try {
  // Validate all four shipping archives before checking the sample addons.
  console.log(execute(process.execPath, ['tools/release.mjs','--check']))
  const standalone = unpack('standalone', name, 'LycheeUI')
  const embedded = unpack('embed', name + '-embed', 'LycheeUI')
  const sample = unpack('static', 'LycheeDemo', 'LycheeDemo')
  const raw = unpack('dynamic', 'demo-dev', 'LycheeDemo')
  const gallery = unpack('gallery', 'LycheeGallery', 'LycheeGallery')
  const studio = unpack('studio', 'StudioKit', 'StudioKit')
  assert.equal(sha(join(standalone, '.lock')), sha(join(root, '.lock')))
  assert.equal(sha(join(standalone, 'LycheeUI.toc')), sha(join(root, 'LycheeUI.toc')))
  console.log(execute(process.execPath, ['tests/verify_snapshot.mjs', standalone]))
  console.log(lua('tests/fixtures/consumer.lua', sample, 'static'))
  console.log(lua('tests/fixtures/consumer.lua', raw, 'dynamic'))
  for (const [id,engine] of Object.entries({standalone,embed:embedded,static:join(sample,'Libs','LycheeUI'),dynamic:join(raw,'Libs','LycheeUI')})) {
    const result = lua('tests/input_events.lua',engine)
    const modes = [...result.matchAll(/Input events passed\s+(\w+)/g)].map(m=>m[1])
    assert.deepEqual(modes,['sync','later','none','set','both'])
    report.packages[id].inputEvents = modes
  }
  for (const id of [20000,20001,20100,20101,20102,20103,20104]) {
    const path = join(dist, id === 20102 ? 'before-100x' : 'before-' + id, 'LycheeUI')
    if (!existsSync(join(path, '.lock'))) continue
    console.log(lua('tests/embedded_upgrade.lua', path, embedded))
    report.upgrades.push(id)
  }
  if (values.clients) {
    const targets = clientTargets(readFileSync(join(standalone, 'Runtime/Core/ClientGate.lua'), 'utf8'))
    report.clients = targets.map(([id,n]) => validate(standalone,id,n))
    report.consumers = [sample,raw,gallery,studio].map(p => validate(p,'retail',120107))
    console.log('Validated', report.clients.length, 'interfaces and', report.consumers.length, 'consumers')
  }
  if (values.emulator) {
    const a = demo(sample, 'static')
    const b = demo(raw, 'dynamic')
    assert.deepEqual(a,b,'compiled and dynamic renderings differ')
    report.sameRender = a
    session(gallery, {}, s => {
      s.lua('LycheeGallery.Show("badges",false)')
      s.actions(wait(15))
      assert.equal(Number(s.lua('return LycheeUI2.version')),lock.loadVersion)
      report.gallery = s.capture(probes+'gallery-package.png')
      s.status()
    })
    console.log('Verified identical compiled and dynamic demo frames and loaded gallery')
  }
  if (values.bundle) bundle()
  writeFileSync(join(dist, 'release-validation.json'), JSON.stringify(report,null,2)+'\n')
} finally {
  const target = realpathSync(work)
  assert.equal(dirname(target),temp)
  assert.equal(target,work)
  rmSync(target, { recursive:true, force:true })
}
