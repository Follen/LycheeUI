import { execFileSync } from 'node:child_process'
import { writeFileSync } from 'node:fs'
import assert from 'node:assert/strict'

const samples = Number(process.argv[2] ?? 21)
assert(Number.isInteger(samples) && samples > 0 && samples <= 99)
const out = ['scenario,mode,round,load_ms,open_ms,total_ms']
for (let round = 1; round <= samples; round++) {
  const cases = ['tiny','medium','repeat','unique']
  const k = round % cases.length
  for (const name of cases.slice(k).concat(cases.slice(0,k))) {
    const modes = round % 2 ? ['dynamic','static'] : ['static','dynamic']
    for (const mode of modes) {
      const line = execFileSync(process.env.LUA51 || 'lua', ['docs/experiments/compiler.lua',name,mode,'first'],
        { encoding:'utf8', windowsHide:true }).trim()
      assert.match(line, /^\d+\.\d+,\d+\.\d+,\d+\.\d+$/)
      out.push([name,mode,round,line].join(','))
    }
  }
}
writeFileSync('dist/compile-experiment/first-view.csv', out.join('\n')+'\n')
console.log('Verified %d fresh processes', out.length-1)
