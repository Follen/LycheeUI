import { execFileSync } from 'node:child_process'
import { readFileSync, readdirSync } from 'node:fs'
import { fileURLToPath } from 'node:url'

const root = fileURLToPath(new URL('../', import.meta.url))
const options = { cwd: root, encoding: 'utf8', windowsHide: true }
const lua = process.env.LUA51 || 'lua'
execFileSync(lua, ['-e', 'assert(_VERSION=="Lua 5.1", "Expected Lua 5.1")'], options)
const directory = new URL('../tests/', import.meta.url)
const suite = readFileSync(new URL('run.lua', directory), 'utf8')
const files = readdirSync(directory).sort()
let count = 0
for (const file of files) {
  if (!file.endsWith('.lua') || ['stubs.lua', 'load.lua', 'embedded_upgrade.lua'].includes(file)) continue
  if (suite.includes('dofile("tests/' + file + '")')) continue
  const result = execFileSync(lua, ['tests/' + file], options)
  if (file === 'run.lua' || process.argv.includes('--verbose')) process.stdout.write(result)
  count++
}
console.log('Lua 5.1 passed in %d isolated processes', count)
const specs = files.filter(file => file.endsWith('.test.mjs')).map(file => 'tests/' + file)
execFileSync(process.execPath, ['--test', '--test-reporter=spec', ...specs], { ...options, stdio: 'inherit' })
