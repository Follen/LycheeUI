import { execFileSync } from 'node:child_process'
import { readFileSync, existsSync, readdirSync } from 'node:fs'
import { dirname, join, resolve } from 'node:path'
import { test } from 'node:test'
import assert from 'node:assert/strict'
import { blocks as fenced, readManuals } from '../tools/check-docs.mjs'

const read = file => readFileSync(file, 'utf8').replaceAll('\r\n', '\n')
const lua = process.env.LUA51 || 'lua'
const options = { encoding: 'utf8', windowsHide: true }
const blocks = file => fenced(read(file),'lua')

test('every current Lua snippet has an execution harness or a byte-identical translation', () => {
  // Onboarding matches quickstart.lua and teams.lua. The consumer suite runs
  // each topic in one namespace. tests/examples.test.mjs supplies extra hosts.
  const expected = {
    'README.md':1, 'README.en.md':1, 'docs/agent-guide.md':2, 'docs/agent-guide.en.md':1,
    'API.md':9, 'docs/v2.md':2, 'docs/v21.md':3,
    'docs/tokens.md':1, 'docs/materials.md':1, 'docs/styles.md':1, 'docs/badges.md':1,
    'docs/glow.md':1, 'docs/layers.md':1, 'docs/timers.md':3, 'docs/settings.md':2,
    'skills/lycheeui-addon/references/authoring.md':2,
    'skills/lycheeui-addon/references/english.md':1,
    'skills/lycheeui-addon/references/compiler.md':1,
  }
  const actual={}
  for (const [file,text] of readManuals()) {
    const n=fenced(text,'lua').length
    if (n && file!=='docs/v1-baseline.md') actual[file]=n
  }
  assert.deepEqual(actual,expected,'Add a runnable case for each new Lua example')
})

test('English and Chinese onboarding match the executable examples', () => {
  for (const suffix of ['', '.en']) {
    assert.equal(blocks('README' + suffix + '.md')[0], read('examples/quickstart.lua').trimEnd())
    assert.equal(blocks('docs/agent-guide' + suffix + '.md').join('\n\n'), read('examples/teams.lua').trimEnd())
  }
  assert.match(execFileSync(lua, ['tests/quickstart.lua'], options), /Both READMEs/)
})

test('consumer examples execute in a fresh namespace and drive their controls', () => {
  for (const [file, verify] of Object.entries({
    tokens: 'assert(changed>=7 and writes>0 and strip:GetWidth()==176 and action:GetWidth()==ui:GetToken("buttonWidth"))',
    materials: 'assert(ui:GetMaterial(b,"surface")==nil and ui:GetMaterial(bar,"fill")==nil)',
    styles: 'assert(button:GetWidth()==160 and ui.Theme.primary[1]==.29); panel:SetWidth(300); ui:FlushLayouts(); assert(button:GetWidth()==100); panel:Fire("OnEnter"); assert(button.label._color==ui.Theme.linkColor)',
    badges: 'assert(inbox.label:GetText()=="99+" and line.items[2].label:GetText()=="Full")',
    glow: 'ns.OnReady(); ns.OnWaiting(); ns.Dispose(); assert(guide.released and flash.released)',
    layers: 'assert(strip.overflowCount==2 and bar.activeCount==3); strip:Release(); slot:Release()',
    timers: 'assert(timers:Remaining("first")); timers:Clear()',
  })) {
    const code = blocks('docs/' + file + '.md').join('\n')
    assert.ok(code.length>0)
    const input = 'local S=dofile("tests/stubs.lua"); S.Install()\nlocal ns={}\ndofile("tests/load.lua")("Demo",ns)\n' +
      'local function sample(...)\n' + code + '\n' + verify + '\nend\nsample("Demo",ns)\n'
    try {
      execFileSync(lua, ['-'], { ...options, input })
    } catch (error) {
      assert.fail(file + '\n' + error.stderr)
    }
  }
  assert.match(execFileSync(lua, ['tests/settings.lua', '.', 'docs/settings.md'], options), /bilingual examples OK/)
})

test('the portable skill uses the same executable skin example in both languages', () => {
  const samples=['authoring','english'].map(s=>blocks('skills/lycheeui-addon/references/'+s+'.md').at(-1))
  assert.ok(samples[0]?.includes('SetMaterial('))
  assert.equal(samples[0],samples[1])
  const input='local S=dofile("tests/stubs.lua"); S.Install()\nlocal ns={};dofile("tests/load.lua")("Kit",ns)\nlocal function run(...)\n'+samples[0]+'\nend\nrun("Kit",ns)'
  execFileSync(lua,['-'],{...options,input})
})

test('repository manual links resolve in a clean checkout', () => {
  const errors = []
  for (const dir of ['.', 'docs']) {
    for (const name of readdirSync(dir).filter(x=>x.endsWith('.md'))) {
      const file = join(dir,name)
      const contents = read(file).replace(/```[\s\S]*?```/g,'')
      for (const [,href] of contents.matchAll(/\[[^\]\n]*\]\(([^)\n]+)\)/g)) {
        const target = href.split('#')[0]
        if (!target || /^(?:https?:|mailto:)/i.test(target)) continue
        const path = resolve(dirname(file),decodeURIComponent(target))
        if (!existsSync(path)) errors.push(file + ' -> ' + href)
      }
    }
  }
  assert.deepEqual(errors, [])
})
