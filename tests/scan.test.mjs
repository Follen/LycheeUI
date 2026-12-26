import test from 'node:test'
import assert from 'node:assert/strict'
import { mkdirSync, mkdtempSync, rmSync, symlinkSync, writeFileSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { join } from 'node:path'
import { scanAddon, scanSource } from '../tools/scan.mjs'

test('reports each declaration once, at the key or call, with its direct factory', () => {
  const source = `ctx.C.Button(p, "ok", 80, function() log(1, 2) end, {
  classes = "w-" .. -- width
      ("1" .. "20"), child = C.Text(p, { ["classes"] = 'small' })
})
  C.Classes(find(x, {a, b}, function() return 1, 2 end), 'quiet')
return { x = 1; ['classes'] = { 'p-4', 'h-' .. '8'; [[shown]], } }`
  assert.deepEqual(scanSource(source, 'ui/Main.lua'), [
    { kind: 'static', file: 'ui/Main.lua', line: 2, column: 3, target: 'Button', value: 'w-120' },
    { kind: 'static', file: 'ui/Main.lua', line: 3, column: 42, target: 'Text', value: 'small' },
    { kind: 'static', file: 'ui/Main.lua', line: 5, column: 3, value: 'quiet' },
    { kind: 'static', file: 'ui/Main.lua', line: 6, column: 17, value: 'p-4 h-8 shown' },
  ])
})

test('keeps nested declarations distinct and only infers direct factory targets', () => {
  const records = scanSource(`C.Classes(ctx.C.Button(p, {classes="inner"}), {"one", "two"})
C.Classes(ready and C.Button(p), "other")
C.Button { classes = "inner", nested = {classes = "child"} }`)
  assert.deepEqual(records.map(r => [r.value, r.target]), [
    ['one two', 'Button'], ['inner', 'Button'], ['other', undefined],
    ['inner', 'Button'], ['child', undefined],
  ])
})

test('decodes Lua escapes, escaped newlines, long strings and long comments', () => {
  const source = String.raw`--[====[ classes = "fake" ]===] C.Classes(b, 'fake') ]====]
local a = { ['cl\097sses'] = "\119-8\032\195\169\t\"ok\"\\\
end" }
C.Classes(C.Button(p), [====[
alpha-75
]===] \n --literal]====])
return {classes='it\'s\na'}`.replaceAll('\n', '\r\n')
  assert.deepEqual(scanSource(source), [
    { kind: 'static', file: '<input>', line: 2, column: 13, value: 'w-8 é\t"ok"\\\nend' },
    { kind: 'static', file: '<input>', line: 4, column: 1, target: 'Button', value: 'alpha-75\n]===] \\n --literal' },
    { kind: 'static', file: '<input>', line: 7, column: 9, value: "it's\na" },
  ])
})

test('never publishes a literal prefix or a partial array as a complete style', () => {
  for (const expr of [
    'names', '"w-" .. width', '("abc" .. var)', 'flag and "a" or "b"', '"a" or other',
    'get("ok", 2)', '{"a", other}', '{"a", "b" .. n}', '{key = "a"}', '{"a"}[1]',
    '"a" ..', '"a" .. ("b" ..)', '"a" + "b"', String.raw`"\300"`,
  ]) {
    for (const source of [`local x={classes=${expr}}`, `C.Classes(x, ${expr})`]) {
      const records = scanSource(source)
      assert.equal(records.length, 1, source)
      assert.equal(records[0].kind, 'dynamic', source)
      assert.ok(records[0].message, source)
      assert.ok(!('value' in records[0]), source)
    }
  }
  for (const source of ['C.Classes(x, "abc"', '{classes = "unterminated', '{classes=[==[abc]==}']) {
    assert.equal(scanSource(source)[0].kind, 'dynamic', source)
  }
})

test('ignores prose, comparisons, ordinary assignments, declarations and non-C calls', () => {
  assert.deepEqual(scanSource(String.raw`
    -- C.Classes(x, "comment")
    print("C.Classes(x, \"string\")", 'classes="text"')
    local doc = [=[{ classes="long" } -- [[fake]] ]=]
    local classes = 'local'
    obj.classes = 'assignment'
    obj["classes"] = 'assignment'
    local t = {classes == 1, classes ~= 2, subclasses = "no"}
    if t.classes == "a" then Other.Classes(t, "b") end
    function C.Classes(target, names) return names end
    --[[ { classes="trailing" } ]]`), [])
})

test('OnUpdate diagnostics follow block scope and do not leak into nested callbacks', () => {
  const records = scanSource(`frame:SetScript("OnUpdate", function()
  if active then C.Classes(x, "w-4") end
  frame:SetScript("OnClick", function() CreateFrame("Button") end)
  for i=1,2 do CreateFrame("Frame") end
end)
CreateFrame("Button")
frame:HookScript([[OnUpdate]], function() C.Button(p) end)
local opts = { OnUpdate=function() C.Classes(x, names) end }
frame:SetScript("OnShow", function() C.Classes(x, "outside") end)`)
  assert.deepEqual(records.map(r => [r.kind, r.line, r.column, r.value]), [
    ['hot', 2, 18, undefined], ['static', 2, 18, 'w-4'],
    ['hot', 4, 16, undefined], ['hot', 7, 43, undefined],
    ['hot', 8, 36, undefined], ['dynamic', 8, 36, undefined], ['static', 9, 38, 'outside'],
  ])
  for (const r of records.filter(r => r.kind === 'hot')) assert.match(r.message, /OnUpdate/)
})

test('scans sorted relative Lua paths only, skipping dependencies and links', t => {
  const dir = mkdtempSync(join(tmpdir(), 'lychee-scan-'))
  t.after(() => rmSync(dir, { recursive: true, force: true }))
  const write = file => writeFileSync(join(dir, file), 'error("do not run")\nreturn {classes="ok"}')
  for (const name of ['.git', '.hidden', 'CVS', 'Dependencies', 'Deps', 'Libs', 'Libraries',
    'VENDOR', 'node_modules', 'diST', 'build', 'TeStS', 'Generated']) {
    mkdirSync(join(dir, 'src', name), { recursive: true })
    write('src/' + name + '/ignored.lua')
  }
  write('z.lua')
  write('src/A.LUA')
  write('a.lua')
  write('notes.lua.txt')
  symlinkSync(join(dir, 'src'), join(dir, 'alias'), 'junction')
  assert.deepEqual(scanAddon(join(dir, 'alias')), [])
  const expected = ['a.lua', 'src/A.LUA', 'z.lua'].map(file =>
    ({ file, kind: 'static', value: 'ok', line: 2, column: 9 }))
  assert.deepEqual(scanAddon(dir), expected)
  assert.deepEqual(scanAddon(dir), expected)
})
