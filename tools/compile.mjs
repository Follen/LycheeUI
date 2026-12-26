import { existsSync, readFileSync } from 'node:fs'
import { join } from 'node:path'
import { spawnSync } from 'node:child_process'
import { scanAddon } from './scan.mjs'

export const library = import.meta.dirname + '/..'
const hex = s => Buffer.from(String(s)).toString('hex')
const own = (object, key) => Object.hasOwn(object, key)

export function configFor(dir, records = []) {
  const path = join(dir, 'lycheeui.json')
  const config = existsSync(path) ? JSON.parse(readFileSync(path, 'utf8')) : {}
  const result = { utilities: Object.create(null), themeDefaults: Object.create(null) }
  const ambiguous = new Set()
  for (const { kind, name, value } of records) {
    if (!own(result, kind)) continue
    const seen = result[kind]
    if (value === undefined || (own(seen, name) && JSON.stringify(seen[name]) !== JSON.stringify(value))) {
      ambiguous.add(kind + ':' + name)
      delete seen[name]
    } else if (!ambiguous.has(kind + ':' + name)) seen[name] = value
  }
  for (const kind of Object.keys(result)) {
    const part = config[kind] ?? {}
    if (Array.isArray(part) || typeof part !== 'object') throw Error('Expected an object for ' + kind)
    Object.assign(result[kind], part)
  }
  for (const [name, value] of Object.entries(result.utilities)) {
    if (typeof value !== 'string' || !name || /[\s:]/.test(name)) throw Error('Invalid utility alias ' + name)
  }
  return result
}

function invoke(keys, { utilities = {}, themeDefaults = {} } = {}, mode = 'query', targets) {
  const lines = []
  for (const [name, value] of Object.entries(utilities)) lines.push(['u', hex(name), hex(value)].join('\t'))
  for (const [name, value] of Object.entries(themeDefaults)) {
    const color = Array.isArray(value) && [3, 4].includes(value.length) && value.every(Number.isFinite)
    const kind = color ? 'c' : ({ number: 'n', boolean: 'b', string: 's' })[typeof value]
    if (!kind) throw Error('Invalid token ' + name)
    lines.push([kind, hex(name), hex(value)].join('\t'))
  }
  lines.push('.')
  for (const key of keys) lines.push('q\t' + hex(key) + '\t' + hex([...(targets?.get(key) ?? [])].join(',')))
  const processResult = spawnSync(process.env.LUA51 || 'lua', [join(library, 'tools/compiler.lua'), library, mode], {
    input: lines.join('\n') + '\n', windowsHide: true, encoding: 'utf8', maxBuffer: 128 * 1024 * 1024,
  })
  if (processResult.error) throw processResult.error
  if (processResult.status) throw Error(processResult.stderr.trim() || 'Lua compiler failed')
  const output = processResult.stdout.trim().split(/\r?\n/).map(line => JSON.parse(line))
  if (output.length !== 1 + keys.length) throw Error('Incomplete Lua results')
  return output
}

export function catalog(config) {
  return invoke([], config, 'catalog')[0]
}

export function compile(keys, config, targets) {
  const unique = [...new Set(keys)].sort()
  const [meta, ...responses] = invoke(unique, config, 'query', targets)
  return { ...meta, entries: new Map(unique.map((key, i) => [key, responses[i]])) }
}

function slots(rule, add, selector = '') {
  for (const [state, body] of Object.entries({ base: rule.base, ...rule.states })) {
    for (const [slot, props] of Object.entries(body ?? {})) {
      for (const [key, value] of Object.entries(props)) add(selector + state + '.' + slot + '.' + key, value)
    }
  }
  for (const branch of rule.conditions ?? []) slots(branch, add, JSON.stringify(branch.when) + '.')
}

export function conflicts(key, entries) {
  const seen = new Map(), messages = new Set()
  for (const word of key.match(/\S+/g) ?? []) {
    const rule = entries.get(word)?.rule
    if (!rule) continue
    slots(rule, (path, value) => {
      const previous = seen.get(path)
      const serialized = JSON.stringify(value)
      if (previous && previous.value !== serialized) {
        messages.add(`${word} overrides ${previous.word} at ${path}`)
      }
      seen.set(path, { word, value: serialized })
    })
  }
  return [...messages]
}

// An explicitly declared runtime value may vary between contexts. Never
// substitute a same-named built-in or let it hide a typo in a different word.
function deferredClasses(records, config) {
  const aliases = new Set(), tokens = new Set(), memo = new Map()
  for (const { kind, name } of records) {
    if (kind === 'utilities' && !own(config.utilities, name)) aliases.add(name)
    if (kind === 'themeDefaults' && !own(config.themeDefaults, name)) tokens.add(name)
  }
  if (!aliases.size && !tokens.size) return
  function fixed(word) {
    const name = word.slice(word.lastIndexOf(':') + 1)
    return !aliases.has(name) && !(name.includes('$') && tokens.has(name.slice(name.lastIndexOf('$') + 1)))
  }
  // Follow references through aliases once per edge. A cycle of static
  // declarations is left to the Lua compiler's usual cycle diagnostic.
  const parents = new Map()
  for (const [name, body] of Object.entries(config.utilities)) {
    for (const word of body.match(/\S+/g) ?? []) {
      if (!fixed(word)) aliases.add(name)
      const child = word.slice(word.lastIndexOf(':') + 1)
      if (!parents.has(child)) parents.set(child, [])
      parents.get(child).push(name)
    }
  }
  for (const name of aliases) for (const parent of parents.get(name) ?? []) aliases.add(parent)
  return key => {
    if (!memo.has(key)) {
      const words = key.match(/\S+/g) ?? []
      const known = words.filter(fixed)
      memo.set(key, known.length === words.length ? key : known.join(' '))
    }
    return memo.get(key)
  }
}

export function inspectAddon(dir, lint = false) {
  const records = scanAddon(dir, true)
  const config = configFor(dir, records)
  const uses = records.filter(r => r.kind === 'static')
  const keys = new Set(uses.map(r => r.value))
  const aliases = Object.create(null)
  for (const source of keys) {
    for (const word of source.match(/[^ \f\t\v\r\n]+/g) ?? []) {
      const key = word.slice(word.lastIndexOf(':') + 1)
      if (!own(config.utilities, key) || own(aliases, key)) continue
      aliases[key] = config.utilities[key]
      keys.add(key)
      keys.add(aliases[key])
    }
  }
  const fixed = deferredClasses(records, config)
  const queries = new Set(keys)
  for (const name of Object.keys(config.utilities)) {
    queries.add(name)
    // Computed calls need not have a literal use site. Their definitions can
    // still contain ordinary utilities worth checking independently.
    if (fixed && fixed(name) !== name) {
      const known = fixed(config.utilities[name])
      if (known) queries.add(known)
    }
  }
  if (fixed) for (const key of queries) if (fixed(key)) queries.add(fixed(key))
  if (lint) for (const key of keys) for (const word of key.match(/\S+/g) ?? []) queries.add(word)
  const targets = new Map()
  for (const use of uses) {
    const { target } = use
    if (!target) continue
    const value = fixed ? fixed(use.value) : use.value
    if (!targets.has(value)) targets.set(value, new Set())
    targets.get(value).add(target)
  }
  const { entries, ...meta } = compile(queries, config, targets)
  const rules = new Map(), diagnostics = [], lintCache = new Map()
  const emitted = new Set([...uses.map(r => r.value), ...Object.keys(aliases)])
  for (const [key, { rule }] of entries) if (emitted.has(key) && rule && (!fixed || fixed(key) === key)) rules.set(key, rule)
  for (const record of records) {
    const { kind, value } = record
    if (kind === 'static') {
      const checked = fixed ? fixed(value) : value
      const row = entries.get(checked)
      const error = row?.error ?? row?.invalidTargets?.[record.target]
      if (error) diagnostics.push({ ...record, kind: 'invalid', message: error })
      else {
        if (checked !== value) diagnostics.push({ ...record, kind: 'dynamic', message: 'Runtime utility or token value. Static words checked separately.' })
        if (lint && checked) {
          if (!lintCache.has(checked)) lintCache.set(checked, conflicts(checked, entries))
          for (const message of lintCache.get(checked)) diagnostics.push({ ...record, kind: 'conflict', message })
        }
      }
    } else if (kind === 'dynamic' || kind === 'hot') diagnostics.push(record)
  }
  for (const key of Object.keys(config.utilities)) {
    const checked = fixed && fixed(key) !== key ? fixed(config.utilities[key]) : key
    const message = checked && entries.get(checked)?.error
    if (!message) continue
    const at = records.find(r => r.kind === 'utilities' && r.name === key)
    diagnostics.push({ file: at?.file ?? 'lycheeui.json', line: at?.line ?? 1, column: at?.column ?? 1,
      kind: 'invalid', value: key, message })
  }
  const contexts = new Map(records.filter(r => r.kind === 'context').map(r => [r.file.toLowerCase(), r]))
  return { ...meta, entries, keys: emitted.size, uses: uses.length, rules, diagnostics, config, aliases, contexts }
}

export const quote = s => '"' + s.replace(/[\x00-\x1f"\\]/g, c => '\\' + c.charCodeAt(0).toString().padStart(3, '0')) + '"'
const reserved = new Set('and break do else elseif end false for function if in local nil not or repeat return then true until while'.split(' '))
export function field(name) {
  return /^[a-zA-Z_]\w*$/.test(name) && !reserved.has(name) ? name : '[ ' + quote(name) + ']'
}

export function generate({ abi, rules, config, entries, aliases: used = config.utilities }) {
  const counts = new Map(), shared = new Map(), lines = [
    'local addon,ns=...',
    'local L=ns and ns.LycheeUI',
    `if not L or L.StyleABI~=${abi} or not L.RegisterCompiledStyles then return end`,
    'local P,R={},{}',
  ]
  function count(value) {
    if (!value || typeof value !== 'object') return
    const key = JSON.stringify(value)
    const n = counts.get(key) ?? 0
    counts.set(key, n + 1)
    if (!n) for (const child of Object.values(value)) count(child)
  }
  function lua(value, args) {
    if (args && typeof value === 'number') return '\0' + (args.push(value) - 1) + '\0'
    if (typeof value === 'string') return quote(value)
    if (typeof value !== 'object') return String(value)
    const key = JSON.stringify(value)
    if (shared.has(key)) return shared.get(key)
    const fields = counts.get(key) > 1 ? null : args
    const child = v => lua(v, fields)
    const body = Array.isArray(value) ? value.map(child) : Object.keys(value).sort().map(k => field(k) + '=' + child(value[k]))
    const source = '{' + body.join(',') + '}'
    if (!(counts.get(key) > 1)) return source
    const ref = `P[${shared.size + 1}]`
    shared.set(key, ref)
    lines.push(ref + '=' + source)
    return ref
  }
  for (const rule of rules.values()) count(rule)
  const rows = [], shapes = new Map(), minSize = 16
  for (const [source, rule] of rules) {
    const args = []
    const pattern = lua(rule, args)
    const row = { source, pattern, args }
    rows.push(row)
    if (!args.length) continue
    if (!shapes.has(pattern)) shapes.set(pattern, [])
    shapes.get(pattern).push(row)
  }
  let packed
  for (const group of shapes.values()) {
    if (group.length < minSize || packed && group.length <= packed.group.length) continue
    // Outliers (e.g. one tall button) stay literal, without disabling a
    // profitable scalar template for the rest of the same structural shape.
    const axes = group[0].args.flatMap((x,i) => group.some(row => row.args[i] !== x) ? [i] : [])
    // Very large numeric families get a column per varying parameter instead
    // of thousands of preallocated rule trees. Ordinary sheets retain the
    // single-scalar fast path and lose their metatable after the last hit.
    if (group.length >= 512 && axes.length && axes.length <= 8) packed = { group, axes }
    else if (axes.length === 1) packed = { group, index: axes[0] }
    else if (axes.length <= 8) for (const index of axes) {
      const parts = new Map()
      for (const row of group) {
        const key = axes.map(i => i === index ? '' : row.args[i]).join(',')
        if (!parts.has(key)) parts.set(key, [])
        parts.get(key).push(row)
      }
      for (const subset of parts.values()) {
        if (subset.length >= minSize && (!packed || subset.length > packed.group.length))
          packed = { group: subset, index }
      }
    }
  }
  const render = (row, param = -1) => row.pattern.replace(/\0(\d+)\0/g, (_, i) => +i === param ? 'v' : String(row.args[i]))
  const templateRows = packed && new Set(packed.group)
  const columns = packed?.axes
  if (packed) lines.push('local V={}')
  if (columns) {
    for (const i of columns) lines.push('local D' + i + '={' + packed.group.map(row => row.args[i]).join(',') + '}')
  }
  let index = 0
  for (const row of rows) {
    const key = '[' + quote(row.source) + ']='
    if (templateRows?.has(row)) lines.push('V' + key + (columns ? ++index : row.args[packed.index]))
    else lines.push('R' + key + render(row))
  }
  if (columns) {
    // Live controls hold their own rules. Keep the last 128 strongly for
    // rapid rebinds, so a tour of a huge catalog does not pin every layout.
    const row = packed.group[0]
    const entry = row.pattern.replace(/\0(\d+)\0/g, (_, i) => columns.includes(+i) ? 'D' + i + '[v]' : String(row.args[i]))
    lines.push('local fixed,recent,n=R,{},0',
      'R=setmetatable({},{__mode="v",__index=function(t,k)',
      ' local v=V[k];if not v then return fixed[k] end',
      ' local entry=' + entry,
      ' t[k]=entry;n=n%128+1;recent[n]=entry',
      ' return entry',
      'end})')
  } else if (packed) {
    lines.push('local remaining=' + packed.group.length,
      'setmetatable(R,{__index=function(t,k)',
      ' local v=V[k];if v==nil then return end',
      ' local entry=' + render(packed.group[0], packed.index),
      ' t[k]=entry;V[k]=nil;remaining=remaining-1',
      ' if remaining==0 then setmetatable(t,nil) end',
      ' return entry',
      'end})')
  }
  const predicates = Object.create(null)
  let predicateCount = 0
  if (entries) for (const name of rules.keys()) {
    if (predicateCount >= 128) break
    const plans = entries.get(name)?.predicates
    if (plans) for (const key of Object.keys(plans)) {
      if (predicateCount >= 128) break
      if (!own(predicates, key)) predicateCount++
      predicates[key] = plans[key]
    }
  }
  const plans = predicateCount > 0
  const aliases = (Object.keys(used).length ? ',' + lua(used) : plans ? ',nil' : '') + (plans ? ',' + lua(predicates) : '')
  lines.push(`L:RegisterCompiledStyles(addon,${abi},R${aliases})`)
  return { source: lines.join('\n') + '\n', pooled: shared.size }
}
