import { crc32, deflateRawSync } from 'node:zlib'
import { readFileSync, mkdirSync, renameSync, rmSync, writeFileSync, readdirSync } from 'node:fs'
import { join, dirname } from 'node:path'
import { library } from './compile.mjs'

export function runtimeFiles(root = library) {
  const xml = readFileSync(join(root, 'embeds.xml'), 'utf8')
  const scripts = [...xml.matchAll(/<Script file="([^"]+)"/g)].map(m => m[1])
  const media = readdirSync(join(root, 'Media')).filter(name => name.endsWith('.tga')).map(name => 'Media/' + name)
  return ['embeds.xml', ...scripts, ...media].sort()
}

export function addLibrary(files, prefix, full = false, root = library) {
  const paths = runtimeFiles(root)
  paths.push('LICENSE') // Distribution metadata stays outside the frozen runtime manifest.
  if (full) paths.push('.lock', 'LycheeUI.toc')
  for (const path of paths) files.set(prefix + path, readFileSync(join(root, path)))
}

export function zip(files, addon) {
  if (!addon || /[\\/:]/.test(addon) || addon === '.' || addon === '..') throw Error('Invalid addon folder')
  if (files.size > 65535) throw Error('ZIP32 entry limit exceeded')
  const data = [], index = [], seen = new Set()
  let offset = 0, indexSize = 0
  for (const path of [...files.keys()].sort()) {
    if (path.split('/').some(p => !p || p === '..' || p === '.') || /[\\:]/.test(path)) throw Error('Invalid path ' + path)
    const id = path.toLowerCase()
    if (seen.has(id)) throw Error('Case collision at ' + path)
    seen.add(id)
    const name = Buffer.from(addon + '/' + path)
    const raw = files.get(path)
    const body = deflateRawSync(raw, { level: 9 })
    const header = Buffer.alloc(30)
    header.writeUInt32LE(0x04034b50)
    header.writeUInt16LE(20, 4)
    header.writeUInt16LE(0x800, 6)
    header.writeUInt16LE(8, 8)
    header.writeUInt16LE(33, 12)
    header.writeUInt32LE(crc32(raw), 14)
    header.writeUInt32LE(body.length, 18)
    header.writeUInt32LE(raw.length, 22)
    header.writeUInt16LE(name.length, 26)
    data.push(header, name, body)
    const central = Buffer.alloc(46)
    central.writeUInt32LE(0x02014b50)
    central.writeUInt16LE(20, 4)
    header.copy(central, 6, 4, 30)
    central.writeUInt32LE(offset, 42)
    index.push(central, name)
    offset += header.length + name.length + body.length
    indexSize += central.length + name.length
  }
  const trailer = Buffer.alloc(22)
  trailer.writeUInt32LE(0x06054b50)
  trailer.writeUInt16LE(files.size, 8)
  trailer.writeUInt16LE(files.size, 10)
  trailer.writeUInt32LE(indexSize, 12)
  trailer.writeUInt32LE(offset, 16)
  return Buffer.concat([...data, ...index, trailer])
}

export function saveZip(path, bytes) {
  if (!path.toLowerCase().endsWith('.zip')) throw Error('Output must be a ZIP file')
  mkdirSync(dirname(path), { recursive: true })
  const temp = path + '.' + process.pid + '.tmp'
  writeFileSync(temp, bytes, { flag: 'wx' })
  try { renameSync(temp, path) } finally { rmSync(temp, { force: true }) }
}
