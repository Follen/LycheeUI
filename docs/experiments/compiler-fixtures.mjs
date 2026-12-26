import { execFileSync } from 'node:child_process'
import { join, resolve } from 'node:path'
import { mkdirSync, writeFileSync } from 'node:fs'
import { createHash } from 'node:crypto'
import { readFileSync } from 'node:fs'

const dir = resolve('dist/compile-experiment')
const id = 'StyleBench'
const rounds = Number(process.argv[2] ?? 5)
const timings = []
for (const [label, count, distinct] of [['tiny', 6, 3], ['medium', 64, 32], ['repeat', 240, 8], ['unique', 240, 240]]) {
  const root = join(dir, 'source', label, id)
  mkdirSync(root, { recursive: true })
  const rows = []
  for (let i = 0; i < count; i++) {
    rows.push(`{classes="w-${96 + i % distinct} h-32 rounded-md label-content bg-card hover:bg-field selected:bg-selected selected:hover:bg-accent pressed:bg-accent-pressed"}`)
  }
  writeFileSync(join(root, id + '.toc'), '## Interface: 120107\n## Version: 1\nMain.lua\n')
  writeFileSync(join(root, 'Main.lua'), `local addon,ns=...
local rows={
${rows.join(',\n')}
}
local ui=ns.LycheeUI:CreateContext({addon=addon,reducedMotion=true,styleStats=ns.stats})
ns.ui,ns.rows=ui,rows
function ns.Open()
 local C=ui.C
 local parent=CreateFrame("Frame",nil,UIParent);parent:SetSize(480,300)
 local buttons={}
 for i=1,#rows do buttons[i]=C.Button(parent,"Button",96,nil,rows[i]) end
 ns.buttons=buttons
end
`)
  const hashes = new Map()
  for (let round = 1; round <= rounds; round++) {
    for (const mode of round % 2 ? ['dynamic', 'static'] : ['static', 'dynamic']) {
      const stage = join(dir, label, mode)
      const out = stage + '.zip'
      const started = performance.now()
      const result = JSON.parse(execFileSync(process.execPath, ['tools/build.mjs', root, '--out', out, '--strict', '--mode', mode],
        { encoding: 'utf8', windowsHide: true }))
      const processMs = performance.now() - started
      const digest = createHash('sha256').update(readFileSync(out)).digest('hex')
      if (hashes.has(mode) && hashes.get(mode) !== digest) throw Error('Non-deterministic ' + mode + label)
      hashes.set(mode, digest)
      if (round === 1) {
        mkdirSync(stage, { recursive: true })
        execFileSync('tar', ['-xf', out, '-C', stage], { windowsHide: true })
      }
      const { ms, nodePeakKiB, generatedBytes, zipBytes, keys, pooled, uses, compiled, version, build } = result
      if (result.diagnostics.length || keys !== distinct || uses !== count || compiled !== (mode === 'static' ? distinct : 0)) {
        throw Error(JSON.stringify(result))
      }
      timings.push({ label, count, mode, round, version, build, keys, compiled, pooled, ms, processMs: +processMs.toFixed(2),
        nodePeakKiB, generatedBytes, zipBytes, sha256: digest })
    }
  }
}
writeFileSync(join(dir, 'build.json'), JSON.stringify(timings, null, 2) + '\n')
console.log('Verified %d full builds', timings.length)
