import { readFileSync, readdirSync, statSync } from 'node:fs'
import { basename, join, relative, resolve, posix, isAbsolute } from 'node:path'
import { parseArgs } from 'node:util'
import { inspectAddon, generate, library } from './compile.mjs'
import { compileMaterials } from './materials.mjs'
import { addLibrary, saveZip, zip } from './package.mjs'

const embed = 'Libs/LycheeUI/embeds.xml'
const generated = 'Generated/Styles.lua'
const gameFile = /\.(?:lua|xml|toc|tga|blp|ttf|otf|mp3|ogg|wav|flac|m2|skin|anim|webm)$/i
const clean = s => s.trim().replaceAll('\\', '/')
const inSource = (path, dir) => {
  const name = relative(dir, path)
  return !isAbsolute(name) && name !== '..' && !name.startsWith('..\\') && !name.startsWith('../')
}

function collect(dir) {
  const files = new Map()
  function walk(prefix) {
    for (const file of readdirSync(join(dir, prefix), { withFileTypes: true })) {
      const path = prefix + file.name
      if (file.name.startsWith('.') || file.isSymbolicLink() || /^libs\/lycheeui$/i.test(path)) continue
      if (file.isDirectory()) {
        if (!/^(?:dist|build|tests|node_modules|__MACOSX)$/i.test(file.name)) walk(path + '/')
      } else if (file.isFile() && (gameFile.test(file.name) || /^(?:licen[cs]e|copying|notice)(?:[.-].*)?$/i.test(file.name))) {
        if (path.toLowerCase() === generated.toLowerCase()) throw Error('Reserved build output in source: ' + path)
        files.set(path, readFileSync(join(dir, path)))
      }
    }
  }
  walk('')
  return files
}

function wire(files, withStyles, contexts, sheets) {
  const index = new Map([...files.keys()].map(path => [path.toLowerCase(), path]))
  const processed = new Map(), active = new Set()
  const entry = embed.toLowerCase()
  const stylePath = generated.replaceAll('/', '\\')
  const tocs = [...files.keys()].filter(path => !path.includes('/') && /\.toc$/i.test(path))
  if (!tocs.length) throw Error('No TOC at the addon root')
  function xml(path) {
    if (processed.has(path)) return processed.get(path)
    if (active.has(path)) throw Error('Cyclic include at ' + path)
    active.add(path)
    const root = posix.dirname(path)
    const src = files.get(path).toString('utf8')
    const order = []
    const updated = src.replace(/<!--[\s\S]*?-->|<!\[CDATA\[[\s\S]*?\]\]>|<(Include|Script)\b[^>]*?\bfile\s*=\s*(['"])([^'"]+)\2[^>]*?(?:\/>|>\s*<\/\1>)/gi,
      (fragment, tag, _, name) => {
        if (!name) return fragment
        const full = posix.join(root, clean(name)).toLowerCase()
        if (full === generated.toLowerCase()) throw Error('Remove the build-only style entry from ' + path)
        if (tag.toLowerCase() === 'script') {
          if (contexts.has(full)) order.push(full)
        } else if (full === entry) {
          order.push(entry)
          if (withStyles) {
            // Keep all generated XML references below their own directory.
            const sheet = posix.join(root, generated)
            if (index.has(sheet.toLowerCase())) throw Error('Reserved build output in source: ' + sheet)
            sheets.add(sheet)
            return fragment + '\n<Script file="' + stylePath + '"/>'
          }
        } else if (index.has(full) && full.endsWith('.xml')) order.push(...xml(index.get(full)))
        return fragment
      })
    if (src !== updated) files.set(path, Buffer.from(updated))
    active.delete(path)
    processed.set(path, order)
    return order
  }
  for (const toc of tocs) {
    const src = files.get(toc).toString('utf8')
    const bom = src.startsWith('\ufeff') ? '\ufeff' : ''
    const newline = src.includes('\r\n') ? '\r\n' : '\n'
    // The output embeds a full runtime. Preserve all unrelated hard dependencies.
    const lines = src.slice(bom.length).split(/\r?\n/).flatMap(line => {
      const dep = /^(\s*##\s*(?:Dependencies|RequiredDeps|Dep)\s*:\s*)(.*)$/i.exec(line)
      if (!dep) return [line]
      const names = dep[2].split(/[,\s]+/).filter(Boolean)
      const keep = names.filter(name => name.toLowerCase() !== 'lycheeui')
      if (names.length === keep.length) return [line]
      return keep.length ? [dep[1] + keep.join(', ')] : []
    })
    const first = lines.findIndex(line => line.trim() && !line.trim().startsWith('#'))
    const order = []
    let insert = -1
    for (const [i, line] of lines.entries()) {
      const ref = posix.normalize(clean(line)).toLowerCase()
      if (ref === generated.toLowerCase()) throw Error('Remove the build-only style entry from ' + toc)
      if (ref === entry) { order.push(entry); insert = i + 1 }
      else if (ref.endsWith('.xml') && index.has(ref)) order.push(...xml(index.get(ref)))
      else if (contexts.has(ref)) order.push(ref)
    }
    const atEntry = order.indexOf(entry)
    if (atEntry !== order.lastIndexOf(entry)) throw Error('Multiple LycheeUI imports from ' + toc)
    if (atEntry > 0) {
      const at = contexts.get(order[0])
      throw Error(at.file + ':' + at.line + ' creates a context before the LycheeUI import in ' + toc)
    }
    if (atEntry < 0) {
      const at = first < 0 ? Math.max(0, lines.length - (lines.at(-1) === '' ? 1 : 0)) : first
      lines.splice(at, 0, embed.replaceAll('/', '\\'))
      insert = at + 1
    }
    if (withStyles && insert >= 0) {
      sheets.add(generated)
      lines.splice(insert, 0, stylePath)
    }
    files.set(toc, Buffer.from(bom + lines.join(newline)))
  }
  return tocs
}

export function inspectMaterialPack(input, config) {
  const dir = resolve(input)
  return compileMaterials(dir, basename(dir), collect(dir), 'auto', config)
}

export function buildAddon(input, { mode = 'auto', out, strict = false } = {}) {
  const start = performance.now()
  if (!['auto', 'static', 'dynamic'].includes(mode)) throw Error('Expected --mode=auto, static or dynamic')
  const dir = resolve(input)
  if (!statSync(dir).isDirectory() || dir === resolve(library)) throw Error('Pass the consumer addon directory')
  const addon = basename(dir)
  const path = resolve(out ?? join(library, 'dist', addon + '.zip'))
  if (inSource(path, dir)) throw Error('Use an output archive outside the consumer source')
  const inspection = inspectAddon(dir, strict)
  const { rules, uses, diagnostics, keys, version, build } = inspection
  const invalid = diagnostics.filter(d => d.kind !== 'dynamic')
  if (strict && invalid.length) throw Error(invalid.map(d => `${d.file}:${d.line}:${d.column} ${d.message}`).join('\n'))
  const files = collect(dir)
  const materials = compileMaterials(dir, addon, files, mode, inspection.config)
  const withStyles = rules.size > 0 && (mode === 'static' || mode === 'auto' && rules.size >= 32)
  const sheets = new Set()
  const tocs = wire(files, withStyles, inspection.contexts, sheets)
  let generatedBytes = 0, pooled = 0
  if (withStyles) {
    const result = generate(inspection)
    const bytes = Buffer.from(result.source)
    generatedBytes = bytes.length * sheets.size
    pooled = result.pooled
    for (const sheet of sheets) files.set(sheet, bytes)
  }
  addLibrary(files, 'Libs/LycheeUI/')
  const bytes = zip(files, addon)
  saveZip(path, bytes)
  return { addon, path, version, build, tocs, files: files.size, uses, keys, compiled: withStyles ? rules.size : 0,
    pooled, generatedBytes, materials, zipBytes: bytes.length, diagnostics,
    ms: +(performance.now() - start).toFixed(2), nodePeakKiB: process.resourceUsage().maxRSS }
}

if (import.meta.main) {
  const { values, positionals } = parseArgs({ allowPositionals: true,
    options: { mode: { type: 'string' }, out: { type: 'string' }, strict: { type: 'boolean' } } })
  if (positionals.length !== 1) throw Error('node tools/build.mjs <addon-dir> [--mode=auto|static|dynamic] [--out file.zip] [--strict]')
  console.log(JSON.stringify(buildAddon(positionals[0], values), null, 2))
}
