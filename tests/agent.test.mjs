import {test} from 'node:test'
import assert from 'node:assert/strict'
import {spawnSync} from 'node:child_process'
import {mkdtempSync, readFileSync, rmSync, writeFileSync} from 'node:fs'
import {join, relative} from 'node:path'
import {tmpdir} from 'node:os'
import {scanSource} from '../tools/scan.mjs'

function query(...args) {
  const p = spawnSync(process.execPath, ['tools/agent.mts', ...args], {encoding:'utf8',windowsHide:true,maxBuffer:4*1024*1024})
  assert.equal(p.status, 0, p.stderr)
  return JSON.parse(p.stdout)
}

test('all public option tables have a discoverable, unique field list and source', () => {
  const entries = query('components')
  for (const member of entries) {
    const {name, file, line, options} = member
    assert.match(file, /^Runtime\//)
    assert.match(readFileSync(file,'utf8').split('\n')[line-1], /function/, name)
    if (!/\b(options|o|spec)\b/.test(member.arguments)) continue
    assert.ok(options?.length, name)
    assert.equal(new Set(options.map(o => o.key)).size, options.length, name)
    for (const {key} of options) assert.match(key,/^[A-Za-z]\w*$/,name)
  }
  const get = name => entries.find(m => m.name===name)
  assert.deepEqual(get('Tag').options,get('Badge').options)
  assert.deepEqual(get('Tag').slots,get('Badge').slots)
  assert.equal(get('Badge').slots.icon,'texture')
  assert.equal(get('IconToggle').slots.icon,'texture')
  assert.ok(query('options','Button','selection').some(o=>o.key==='selectionMark'))
  assert.deepEqual(query('options','ColorPicker','mode')[0].values,['wheel','channels'])
  assert.equal(query('options','Badge','tone')[0].values.length,8)
  assert.deepEqual(query('options','TimerBar','precision')[0].values,[0,1,2])
})

test('compound completion is target aware, carries color previews and respects addon aliases', () => {
  const found = query('complete','selected:hover:bg-selected','--target','Button')
  assert.match(found.find(x=>x.token==='selectedHover').hex,/^#[0-9A-F]{8}$/)
  assert.deepEqual(query('complete','selected:hover:bg-selected','--target','Icon'),[])
  assert.deepEqual(query('complete','hover:act','--target','Button','--addon','examples/LycheeDemo'),[{name:'hover:action'}])
  const row = query('inspect','bg-card label-content icon-danger w-24 w-52','--target','Tag')
  assert.equal(row.slotCheck,'declared')
  assert.equal(row.rule.base.root.width,52)
  assert.equal(row.conflicts.length,1)
  assert.equal(query('inspect','h-24','--target','Meter').slotCheck,'runtime')
})

test('editor snippets carry literal token signs and placeholders and check distinguishes hot and dynamic calls', t => {
  const root=mkdtempSync(join(tmpdir(),'lychee-tools-'))
  t.after(()=>{
    assert.match(relative(tmpdir(),root),/^lychee-tools-[A-Za-z0-9]+$/)
    rmSync(root,{recursive:true,force:true})
  })
  const out=join(root,'x.code-snippets')
  const {entries}=query('snippets','--out',out,'--addon','examples/LycheeDemo')
  const snippets=JSON.parse(readFileSync(out,'utf8'))
  assert.equal(entries,Object.keys(snippets).length)
  assert.equal(snippets['LycheeUI bg-$demoAccent'].body,'bg-\\$demoAccent')
  assert.equal(snippets['LycheeUI C.Badge'].body,'C.Badge(${1:parent}, ${2:text}, ${3:options})')
  assert.equal(snippets['LycheeUI action'].prefix,'lu-action')
  writeFileSync(join(root,'Probe.lua'),`
local function update() C.Badge(p, 42) end
frame:SetScript("OnUpdate", update)
C.Classes(label, "text-"..tone)
`)
  const p=spawnSync(process.execPath,['tools/agent.mts','check',root],{encoding:'utf8',windowsHide:true})
  assert.equal(p.status,1,p.stderr)
  assert.deepEqual(JSON.parse(p.stdout).diagnostics.map(d=>d.kind),['hot','dynamic'])
})

test('named update detection follows direct local references and skips the pure snap helper', () => {
  const rows=scanSource(`
local function normal() C.Badge(p, "x") end
local draw = function() C.Tag(p, "x"); C.Snap(1.2,1) end
frame:SetScript("OnShow",normal)
frame:HookScript("OnUpdate",draw)
do local function draw() C.Button(p) end end
local function other() C.Button(p) end
other = nil
frame:SetScript("OnUpdate",other)
`)
  assert.deepEqual(rows.filter(r=>r.kind==='hot').map(r=>r.target),['Tag'])
})
