// Optional scaffolder. Uses Node built-ins and local LycheeUI files only.
import { parseArgs } from 'node:util'
import { basename, dirname, join, resolve } from 'node:path'
import { lstatSync, mkdirSync, readFileSync, readdirSync, writeFileSync } from 'node:fs'

const usage = 'node new-addon.mjs <new-addon-folder> --interface <number> (--library <LycheeUI-root> | --standalone)'
function create() {
  const { values, positionals } = parseArgs({
    allowPositionals: true,
    options: { library: { type: 'string' }, standalone: { type: 'boolean' }, interface: { type: 'string' }, help: { type: 'boolean' } }
  })
  if (values.help) { console.log(usage); return }
  if (positionals.length !== 1 || !positionals[0] || Boolean(values.library) === Boolean(values.standalone)) throw Error(usage)
  if (!/^[1-9][0-9]*$/.test(values.interface || '')) throw Error('Pass the numeric Interface for the target client.')
  const target = resolve(positionals[0])
  const name = basename(target)
  if (!/^[A-Za-z][A-Za-z0-9_]*$/.test(name) || /^(con|prn|aux|nul|com\d|lpt\d|lycheeui)$/i.test(name)) {
    throw Error('Choose a unique starter name beginning with an ASCII letter, followed by letters, digits or underscores.')
  }
  if (lstatSync(target, {throwIfNoEntry:false})) throw Error('Destination exists. Edit it in place or select an unused folder: ' + target)
  const files = new Map()
  const load = values.standalone ? '## Dependencies: LycheeUI' : 'Libs\\LycheeUI\\embeds.xml'
  files.set(name + '.toc', ['## Interface: ' + values.interface, '## Title: ' + name, '## Version: 0.1.0', load, 'Main.lua', ''].join('\n'))
  files.set('Main.lua', readFileSync(new URL('../assets/Main.lua', import.meta.url)))
  if (values.library) {
    const root = resolve(values.library)
    const read = file => {
      let path = root
      for (const part of file.split('/')) {
        if (!part || part === '.' || part === '..' || /[:\\]/.test(part)) throw Error('Unexpected library path: ' + file)
        path = join(path, part)
        if (lstatSync(path).isSymbolicLink()) throw Error('Use an unpacked library without nested links: ' + file)
      }
      if (!lstatSync(path).isFile()) throw Error('Missing library file: ' + file)
      const bytes = readFileSync(path)
      files.set('Libs/LycheeUI/' + file, bytes)
      return bytes
    }
    const xml = read('embeds.xml').toString('utf8').replace(/<!--[\s\S]*?-->/g, '')
    const refs = [...xml.matchAll(/<Script\b[^>]*\bfile\s*=\s*["']([^"']+)["']/gi)].map(m => m[1].replaceAll('\\', '/'))
    if (!refs.length || /<Include\b/i.test(xml) || refs.some(p => !/^Runtime\/.+\.lua$/i.test(p))) {
      throw Error('Expected LycheeUI 2.x embeds.xml with direct Runtime Lua scripts. Check the library version.')
    }
    for (const file of refs) read(file)
    const art = readdirSync(join(root, 'Media')).filter(file => /\.tga$/i.test(file))
    if (!art.length) throw Error('The library has no Media/*.tga files.')
    for (const file of art) read('Media/' + file)
    for (const file of readdirSync(root).filter(n => /^(?:licen[cs]e|copying|notice)(?:[.-].*)?$/i.test(n))) read(file)
  }
  // Main.lua also ships in dependency-only starters. Scope the notice to LycheeUI.
  const license = readFileSync(new URL('../LICENSE', import.meta.url))
  if (!files.get('Libs/LycheeUI/LICENSE')?.equals(license)) files.set('LICENSE-LycheeUI.txt', license)
  // Preflight above completes before creating anything. Never merge into an existing addon.
  mkdirSync(dirname(target), {recursive:true})
  mkdirSync(target)
  for (const [path, bytes] of files) {
    const dest = join(target, path)
    mkdirSync(dirname(dest), {recursive:true})
    writeFileSync(dest, bytes, {flag:'wx'})
  }
  console.log(JSON.stringify({addon:name, path:target, files:files.size, command:'/'+name.toLowerCase(), mode:values.standalone?'dependency':'embedded'}, null, 2))
}
try { create() } catch (err) { console.error(err.message); process.exitCode = 1 }
