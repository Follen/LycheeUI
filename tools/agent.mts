import { parseArgs } from 'node:util'
import { mkdirSync, writeFileSync } from 'node:fs'
import { dirname, resolve } from 'node:path'
import { catalog, compile, configFor, conflicts, inspectAddon } from './compile.mjs'
import type { Catalog, Config, Token, Member, Rule } from './compile.mjs'
import { scanAddon } from './scan.mjs'
import { inspectMaterialPack } from './build.mjs'
import { componentOptions } from './options.mts'

const frameFactories = new Set([
  'Button', 'Box', 'Check', 'Checkbox', 'CheckMark', 'Choice', 'ChoiceTrigger', 'Column', 'Columns', 'Container',
  'Draggable', 'Edit', 'Field', 'Fill', 'GameIcon', 'Glyph', 'Group', 'Header', 'Icon', 'IconButton', 'List',
  'Modal', 'NativeButton', 'NativeFrame', 'NativeInput', 'Navigation', 'Notice', 'Number', 'Panel', 'Row',
  'ScrollBar', 'Segmented', 'Selection', 'Shadow', 'Slider', 'Surface', 'TableHeader', 'Text', 'Tooltip', 'VirtualList',
])

function swatch(value: Token): string | undefined {
  if (value.type !== 'color') return
  return '#' + value.default.map(n => Math.round(n * 255).toString(16).padStart(2, '0')).join('').toUpperCase()
}

const children: Record<string, string> = {
  Tag:'Badge', BadgeGroup:'Badge', List:'ListRow ScrollBar Selection', VirtualList:'ListRow ScrollBar Selection',
  DataTable:'ListRow Button ScrollBar', Tree:'ListRow ScrollBar', LogView:'ListRow ScrollBar', ReorderList:'ListRow Button',
  CommandPalette:'Edit ListRow', MultiSelect:'ChoiceTrigger ListRow', Choice:'ChoiceTrigger Menu', SearchBox:'Edit IconButton',
  Number:'Edit', ValidatedInput:'Edit', IconPicker:'IconButton Image', KeyRecorder:'Button', NativeButton:'Panel', NativeInput:'Field',
  ConfirmDialog:'Modal Button', NotificationQueue:'Notice', ToggleButton:'Button', IconToggle:'IconButton', ChipGroup:'Button',
  SwatchGroup:'Button', Tabs:'Button Selection', Disclosure:'Button', Pagination:'IconButton', TableHeader:'Button',
  EmptyState:'Glyph', StateView:'Button Glyph', VirtualGrid:'Native', NativeFrame:'Native', Box:'Panel Border Shadow',
}
const formats: Record<string,string> = {
  image:'FileID, path, {file,uv={left,right,top,bottom}}, {sprite}; a panel can use slice={w,h,l,r,t,b}',
  rail:'rails.tga 512x256', arc:'arcs.tga 1024x512', shadow:'shadow-*.tga 128x128', border:'borders.tga 512x256',
  glow:'glow.tga 1024x512', orbit:'glow-loop.tga 512x256', ant:'glow-ant.tga 256x256',pixel:'glow-pixel.tga 256x256',
  mask:'square alpha mask',wheel:'color-wheel.tga 256x256',controls:'color-controls.tga 256x64',
}
function materialInfo(c: Catalog,name: string) {
  const slots=Object.hasOwn(c.materials,name)?c.materials[name]:undefined
  const via=Object.hasOwn(children,name)?children[name]?.split(' '):undefined
  if (slots) return { status:name==='Native'?'manual':'direct', slots,
    limits: Object.values(slots).some(v=>v!=='image') ? 'Renderer-specific format. Match template layout. Masks need existing regions.' :
      'Nine-slice requires a panel. Optional or lazy parts must exist. Inspect docs/materials.md.',
    requires: 'materials={} or liveMaterials=true before construction, or explicitly bind the target',
    formats:Object.fromEntries(Object.entries(slots).map(([k,v])=>[k,formats[v]])) }
  if (via) return { status:'composed', via, slots: Object.fromEntries(via.map(k=>[k,c.materials[k]])) }
  if (!Object.hasOwn(c.components,name)) throw Error('Unknown material component '+name)
  return {status:['Icon','Sprite'].includes(name)?'content':'no-independent-slot'}
}

function members(c: Catalog) {
  return Object.entries(c.components).map(([name, declaration]) => {
    const signature = 'C.' + name + '(' + declaration.arguments + ')'
    const visual = declaration.kind === 'widget' || frameFactories.has(name)
    const source = name === 'IconToggle' ? 'IconButton' : name === 'ToggleButton' || name === 'ChoiceTrigger' ? 'Button' : name
    const recipe = c.recipes[source.charAt(0).toLowerCase() + source.slice(1)]
    const variants = Object.keys(recipe?.variants ?? {})
    return { name, signature, visual, materials: materialInfo(c,name), ...declaration, slots: declaration.slots, variants, options: componentOptions(name, variants) }
  })
}

function enumerate(c: Catalog) {
  const u = c.utilities
  const names = new Set([...Object.keys(u.static), ...Object.keys(c.aliases)])
  const palette = new Map<string, string>()
  for (const [key, token] of Object.entries(u.colors)) palette.set(key, token)
  for (const [family, levels] of Object.entries(u.palette)) {
    for (const n of levels) palette.set(family + '-' + n, family + n)
  }
  for (const [name, token] of Object.entries(c.tokens)) {
    if (token.type === 'color' && /^[a-zA-Z]\w*$/.test(name)) palette.set('$' + name, name)
  }
  for (const key of Object.keys(u.radii)) names.add('rounded-' + key)
  for (const key of u.dimensions) {
    for (const step of [1, 2, 4, 6, 8, 12, 16, 20, 24, 32, 40, 48, 64, 80, 100]) names.add(key + '-' + step)
  }
  for (const size of ['1/2', '1/3', '2/3', '1/4', '3/4']) for (const key of ['w', 'h', 'basis']) names.add(key + '-' + size)
  const colors = new Map<string, string>()
  for (const key of u.colorSlots) {
    for (const [suffix, token] of palette) {
      const name = key + '-' + suffix
      names.add(name)
      colors.set(name, token)
    }
  }
  return { names: [...names].sort(), colors }
}

function preview(rule: Rule, c: Catalog) {
  const resolved = new Map<string, unknown>()
  function visit(value: unknown) {
    if (typeof value === 'string' && Object.hasOwn(c.tokens, value)) {
      const token = c.tokens[value]
      if (token) resolved.set(value, { value: token.default, hex: swatch(token) })
    } else if (typeof value === 'object' && value) {
      for (const child of Object.values(value)) visit(child)
    }
  }
  visit(rule)
  return Object.fromEntries(resolved)
}

function oneClass(source: string, c: Catalog, cfg: Config | undefined, target: string | undefined) {
  const words = source.match(/\S+/g) ?? []
  const queries = [source, ...words]
  const targets = target ? new Map([[source, new Set([target])]]) : undefined
  const { entries } = compile(queries, cfg, targets)
  const row = entries.get(source)
  if (!row || !row.rule) throw Error(row?.error ?? 'Missing class record')
  const error = target && row.invalidTargets?.[target]
  if (error) throw Error(target + ' ' + error)
  const slotCheck = target ? (c.components[target]?.slots ? 'declared' : 'runtime') : undefined
  return { source, target, slotCheck, rule: row.rule, values: preview(row.rule, c), conflicts: conflicts(source, entries) }
}

export function complete(c: Catalog, prefix: string, cfg?: Config, target?: string) {
  const cut = prefix.lastIndexOf(':') + 1
  const state = prefix.slice(0, cut), search = prefix.slice(cut)
  const { names, colors } = enumerate(c)
  const keys = names.filter(name => name.startsWith(search)).map(name => state + name)
  const targets = target ? new Map(keys.map(key => [key, new Set([target])])) : undefined
  const { entries } = compile(keys, cfg, targets)
  return keys.flatMap(name => {
    const row = entries.get(name)
    if (!row?.rule || (target && row.invalidTargets?.[target])) return []
    const base = name.slice(cut)
    const token = Object.hasOwn(c.aliases, base) ? undefined : colors.get(base)
    const field = token && c.tokens[token]
    return [{ name, token, hex: field ? swatch(field) : undefined }]
  })
}

function signatureSnippet(name: string, method: Member) {
  const args = method.arguments.split(', ').filter(Boolean).map((arg, i) => '$' + '{' + (i + 1) + ':' + arg + '}')
  return 'C.' + name + '(' + args.join(', ') + ')'
}

function snippets(c: Catalog, cfg?: Config) {
  const out: Record<string, { scope: string, prefix: string, body: string, description: string }> = {}
  for (const [name, m] of Object.entries(c.components)) {
    out['LycheeUI C.' + name] = { scope: 'lua', prefix: 'lc-' + name, body: signatureSnippet(name, m), description: name + '(' + m.arguments + ')' }
  }
  for (const entry of complete(c, '', cfg)) {
    const description = [entry.name, entry.token, entry.hex].filter(Boolean).join(' · ')
    out['LycheeUI ' + entry.name] = { scope: 'lua', prefix: 'lu-' + entry.name,
      body: entry.name.replace(/[\\$}]/g, c => '\\' + c), description }
  }
  for (const name of [...c.utilities.combinations, ...c.utilities.states.map(s => 'group-' + s)]) {
    out['LycheeUI state ' + name] = { scope: 'lua', prefix: 'ls-' + name, body: name + ':$0', description: 'LycheeUI ' + name }
  }
  return out
}

const usage = [
  'node tools/agent.mts api [prefix]',
  'node tools/agent.mts catalog | components [prefix] | component <name> | tokens [prefix] | token <name>',
  'node tools/agent.mts states | icons [prefix] | utilities | complete [prefix] | inspect <classes> [--target Button]',
  'node tools/agent.mts options <name> [prefix] | materials [name] | skin <addon-dir>',
  'node tools/agent.mts check <addon-dir> [--strict]',
  'node tools/agent.mts snippets --out dist/lycheeui.code-snippets [--addon <addon-dir>]',
]
function main() {
  const { positionals, values } = parseArgs({ allowPositionals: true, options: {
    addon: { type: 'string' }, target: { type: 'string' }, out: { type: 'string' }, strict: { type: 'boolean' },
  } })
  const [command, ...args] = positionals
  const key = args.join(' ')
  if (!command || command === 'help') return usage
  if (command === 'check' || command === 'skin') {
    const dir = key || values.addon
    if (!dir) throw Error('Pass a consumer directory')
    const { uses, rules, keys, diagnostics, config } = inspectAddon(dir, true)
    const materials=inspectMaterialPack(dir, config)
    if (command === 'skin') return materials ?? { compiled:false, reason:'no materials.source' }
    const hasError = diagnostics.some(d => d.kind === 'invalid' || d.kind === 'hot' || (values.strict && d.kind === 'conflict'))
    if (hasError) process.exitCode = 1
    return { ok: !hasError, uses, keys, resolved: rules.size, diagnostics, materials }
  }
  const cfg = values.addon ? configFor(values.addon, scanAddon(values.addon, true)) : undefined
  const c = catalog(cfg)
  const target = values.target
  if (target && !Object.hasOwn(c.components, target)) throw Error('Unknown component ' + target)
  switch (command) {
    case 'catalog': return { ...c, members: members(c) }
    case 'api': return Object.entries(c.methods).filter(([id]) => id.startsWith(key))
      .map(([id, row]) => ({ name: id, signature: id + '(' + row.arguments + ')', ...row }))
    case 'materials': return key ? materialInfo(c,key) : { slots:c.materials, formats, children, guide:'docs/materials.md' }
    case 'options': {
      const [name, prefix = ''] = args
      const member = members(c).find(m => m.name === name)
      if (!member) throw Error('Unknown component ' + name)
      return (member.options ?? []).filter(o => o.key.startsWith(prefix))
    }
    case 'component': {
      const found = members(c).find(m => m.name === key)
      if (!found) throw Error('Unknown component ' + key)
      return found
    }
    case 'components': return members(c).filter(m => m.name.toLowerCase().startsWith(key.toLowerCase()))
    case 'token':
    case 'tokens': {
      const entries = Object.entries(c.tokens).filter(([name]) => command === 'token' ? name === key : name.startsWith(key))
        .map(([name, token]) => ({ name, ...token, hex: swatch(token) }))
      if (command === 'token' && !entries.length) throw Error('Unknown token ' + key)
      return command === 'token' ? entries[0] : entries
    }
    case 'states': return { order: c.utilities.states, combinations: c.utilities.combinations,
      examples: ['selected:hover:bg-selected-hover', 'group-hover/row:icon-brand-300', '@md/pane:checked:label-tint'] }
    case 'utilities': return { ...c.utilities, aliases: c.aliases, properties: c.properties, slots: c.slots }
    case 'icons': return Object.keys(c.sprites).filter(name => name.startsWith(key))
    case 'complete': return complete(c, key, cfg, target)
    case 'inspect': return oneClass(key, c, cfg, target)
    case 'snippets': {
      const output = resolve(values.out ?? 'dist/lycheeui.code-snippets')
      if (!output.endsWith('.code-snippets')) throw Error('Use a .code-snippets destination')
      const data = snippets(c, cfg)
      mkdirSync(dirname(output), { recursive: true })
      writeFileSync(output, JSON.stringify(data, null, 2) + '\n')
      return { output, entries: Object.keys(data).length }
    }
    default: throw Error('Unknown command ' + command)
  }
}
if (import.meta.main) {
  try { console.log(JSON.stringify(main(), null, 2)) }
  catch (error) {
    console.error(JSON.stringify({ ok: false, error: error instanceof Error ? error.message : String(error) }))
    process.exitCode = 1
  }
}
