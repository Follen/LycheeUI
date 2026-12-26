import { isUtf8 } from 'node:buffer'
import { lstatSync, readdirSync, readFileSync } from 'node:fs'
import { join } from 'node:path'

const escapes = { a: '\x07', b: '\b', f: '\f', n: '\n', r: '\r', t: '\t', v: '\v' }

function unquote(raw) {
  if (!raw.includes('\\')) return raw
  // Lua decimal escapes encode bytes, including individual bytes of UTF-8.
  let valid = true
  const bytes = Buffer.from(raw).toString('latin1').replace(/\\(\d{1,3}|.)/gs, (_, code) => {
    if (!/^\d/.test(code)) return escapes[code] ?? code
    if (+code > 255) valid = false
    return String.fromCharCode(+code)
  })
  if (!valid) return
  const buffer = Buffer.from(bytes, 'latin1')
  // Lua strings are bytes. A replacement character would silently change a key.
  if (isUtf8(buffer)) return buffer.toString()
}

const closers = new Map([
  ['(', ')'], ['[', ']'], ['{', '}'], ['function', 'end'],
  ['if', 'end'], ['do', 'end'], ['repeat', 'until'],
])

function lex(source) {
  source = source.replace(/\r\n|\n\r|\r/g, '\n')
  const next = /\s+|--(?:\[(=*)\[|[^\n]*)|\[(=*)\[|"(?:\\.|[^"\\\n])*"|'(?:\\.|[^'\\\n])*'|[a-zA-Z_]\w*|[<>=~]=|\.{2,3}|./gsy
  const root = { items: [] }
  const stack = [root]
  let line = 1, lineStart = 0, match
  while ((match = next.exec(source))) {
    const [text, comment, long] = match
    const token = { text, line, column: match.index - lineStart + 1 }
    if (long !== undefined || comment !== undefined) {
      const close = ']' + (long ?? comment) + ']'
      const end = source.indexOf(close, next.lastIndex)
      if (end !== -1 && long !== undefined) {
        token.value = source.slice(next.lastIndex, end).replace(/^\n/, '')
      }
      next.lastIndex = end === -1 ? source.length : end + close.length
    } else if (text[0] === '"' || text[0] === "'") {
      if (text.length === 1) {
        const end = source.indexOf('\n', next.lastIndex)
        next.lastIndex = end === -1 ? source.length : end
      } else token.value = unquote(text.slice(1, -1))
    }
    for (let i = match.index; i < next.lastIndex; i++) {
      if (source[i] === '\n') { line++; lineStart = i + 1 }
    }
    if (/^\s|^--/.test(text)) continue
    const parent = stack.at(-1)
    if (text === closers.get(parent.text)) {
      stack.pop().closed = true
    } else {
      parent.items.push(token)
      if (closers.has(text)) {
        // A malformed file must not exhaust the scanner's JS call stack.
        if (stack.length > 256) return { items: [], deep: token }
        token.items = []
        stack.push(token)
      }
    }
  }
  return root
}

function fieldEnd({ items, text }, start) {
  let i = start
  while (i < items.length && items[i].text !== ',' && !(text === '{' && items[i].text === ';')) i++
  return i
}

function literal(items, allowArray = true) {
  const first = items[0]
  if (allowArray && items.length === 1 && first.text === '{' && first.closed) {
    const parts = []
    for (let i = 0; i < first.items.length; i++) {
      const end = fieldEnd(first, i)
      const part = literal(first.items.slice(i, end), false)
      if (part === undefined) return
      parts.push(part)
      i = end
    }
    return parts.join(' ')
  }
  if (items.length % 2 === 0) return
  let value = ''
  for (let i = 0; i < items.length; i += 2) {
    if (i && items[i - 1].text !== '..') return
    const token = items[i]
    const part = token.text === '(' && token.closed
      ? literal(token.items, allowArray && items.length === 1) : token.value
    if (part === undefined) return
    value += part
  }
  return value
}

const createsFrame = new Set([
  'Button', 'IconButton', 'Surface', 'Notice', 'Field', 'Edit', 'Number', 'ChoiceTrigger',
  'Choice', 'Check', 'Checkbox', 'ScrollBar', 'List', 'TableHeader', 'Slider', 'Segmented',
  'Tag', 'Navigation', 'Tooltip', 'Modal', 'Fill', 'Text', 'Icon', 'GameIcon', 'Glyph', 'Panel', 'Shadow', 'CheckMark',
  'VirtualList', 'Row', 'Column', 'Selection', 'Header', 'NativeButton', 'NativeInput', 'NativeFrame',
])
let discovered = false
function createsWidget(name) {
  if (!name || name === 'Snap' || name === 'RadialLayout') return false
  if (!discovered) {
    const root = join(import.meta.dirname, '..')
    const xml = readFileSync(join(root, 'embeds.xml'), 'utf8')
    for (const [, path] of xml.matchAll(/<Script file="([^"]+)"/g)) {
      const source = readFileSync(join(root, path), 'utf8')
      for (const [, method] of source.matchAll(/function (?:F|factories|\w+\.WidgetFactories)\.(\w+)\(/g)) createsFrame.add(method)
    }
    discovered = true
  }
  return createsFrame.has(name)
}
const constructs = new Set(['CreateFrame', 'CreateTexture', 'CreateFontString', 'CreateMaskTexture', 'CreateAnimationGroup', 'CreateContext'])

function key(token) {
  if (!token) return
  if (token.text !== '[') return token.text
  if (token.closed && token.items.length === 1) return token.items[0].value
}

function factory(items, i) {
  if (items[i - 3]?.text === 'C' && items[i - 2].text === '.') return items[i - 1].text
}

function receiverFactory(args, end) {
  if (args[end - 1]?.text !== '(' || end < 4 || end % 2) return
  for (let i = 0; i < end - 4; i += 2) {
    if (!/^[a-zA-Z_]\w*$/.test(args[i].text) || args[i + 1].text !== '.') return
  }
  return factory(args, end - 1)
}

function tokenLiteral(items) {
  if (!items.length) return
  if (items.length === 1 && ['true', 'false'].includes(items[0].text)) return items[0].text === 'true'
  const source = items.map(t => t.text).join('')
  if (/^-?(?:\d+\.?\d*|\.\d+)(?:[eE][+-]?\d+)?$/.test(source) && Number.isFinite(Number(source))) return Number(source)
  const first = items[0]
  if (items.length !== 1 || first.text !== '{' || !first.closed) return literal(items, false)
  const color = []
  for (let i = 0; i < first.items.length; i++) {
    const end = fieldEnd(first, i)
    const n = tokenLiteral(first.items.slice(i, end))
    if (typeof n !== 'number') return
    color.push(n)
    i = end
  }
  if (color.length === 3 || color.length === 4) return color
}

function markUpdates(items) {
  let local
  for (let i = 0; i < items.length; i++) {
    const token = items[i]
    const prev = items[i - 1]?.text
    if (token.text === 'function' && prev === 'local' && token.items[1]?.text === '(') {
      local ??= new Map()
      local.set(token.items[0].text, token)
    } else if (items[i + 1]?.text === '=' && prev !== '.' && prev !== ':') {
      if (prev === 'local' && items[i + 2]?.text === 'function') {
        local ??= new Map()
        local.set(token.text, items[i + 2])
      } else local?.delete(token.text)
    }
    if (token.text !== '(' || (prev !== 'SetScript' && prev !== 'HookScript')) continue
    const args = token.items
    if (args.length !== 3 || args[0].value !== 'OnUpdate' || args[1].text !== ',') continue
    const fn = args[2].text === 'function' ? args[2] : local?.get(args[2].text)
    if (fn) fn.update = true
  }
}

export function scanSource(source, file = '<input>', declarations = false) {
  const records = []
  function report({ line, column }, kind, detail, target) {
    const record = { kind, file, line, column, ...detail }
    if (target) record.target = target
    records.push(record)
  }
  function classes(at, group, start, target) {
    const end = fieldEnd(group, start)
    const value = group.closed ? literal(group.items.slice(start, end)) : undefined
    if (value === undefined) report(at, 'dynamic', { message: 'Expected a literal class string or string array.' }, target)
    else report(at, 'static', { value }, target)
  }
  function visit(group, hot = false, target) {
    const { items } = group
    if (items.length > 1) markUpdates(items)
    const params = group.text === 'function' ? items.findIndex(t => t.text === '(') : -1
    if (params > 0 && items[params - 1].text === 'OnUpdate') hot = true
    for (let i = params + 1; i < items.length; i++) {
      const token = items[i]
      if (token.text === 'LycheeUI' || token.text === 'LycheeUI2') namesLibrary = true
      const prev = items[i - 1]?.text
      if (group.text === '{' && (!i || prev === ',' || prev === ';') &&
          key(token) === 'classes' && items[i + 1]?.text === '=') {
        classes(token, group, i + 2, target)
      }
      if (declarations && token.text === '{' && token.closed && prev === '=') {
        const field = key(items[i - 2])
        if (field === 'utilities' || field === 'themeDefaults') {
          for (let j = 0; j < token.items.length; j++) {
            const end = fieldEnd(token, j)
            const name = key(token.items[j])
            if (name && token.items[j + 1]?.text === '=') {
              const rhs = token.items.slice(j + 2, end)
              const value = field === 'utilities' ? literal(rhs, false) : tokenLiteral(rhs)
              report(token.items[j], field, { name, value })
            }
            j = end
          }
        }
      }
      if (!token.items) continue
      if (token.text === 'function') {
        visit(token, token.update || (prev === '=' && key(items[i - 2]) === 'OnUpdate'))
        continue
      }
      const call = token.text === '(' || token.text === '{'
      const name = call && factory(items, i)
      const args = token.items
      if (name === 'Classes' && token.text === '(') {
        const comma = fieldEnd(token, 0)
        const receiver = fieldEnd(token, comma + 1) === args.length ? receiverFactory(args, comma) : undefined
        if (hot) report(items[i - 3], 'hot', { message: 'C.Classes inside OnUpdate.' }, receiver)
        classes(items[i - 3], token, comma + 1, receiver)
      } else if (hot && call && (createsWidget(name) || constructs.has(prev))) {
        report(items[i - (name ? 3 : 1)], 'hot', { message: 'Frame creation inside OnUpdate.' }, name)
      }
      const directOption = token.text === '{' && group.text === '(' && target !== 'Classes'
      visit(token, hot, name || (directOption && target))
    }
  }
  let namesLibrary = false
  const root = lex(source)
  if (root.deep) report(root.deep, 'dynamic', { message: 'Lua nesting exceeds the static scanner limit.' })
  else visit(root)
  if (declarations && namesLibrary) {
    const entry = root.items.find((t, i, a) => t.text === 'CreateContext' && a[i-1]?.text === ':' &&
      (a[i+1]?.text === '(' || a[i+1]?.text === '{'))
    if (entry) report(entry, 'context', {})
  }
  return records
}

const excluded = /^(?:dependencies|deps|libs|libraries|vendor|node_modules|dist|build|tests|generated|cvs|_darcs)$/i

export function scanAddon(directory, declarations = false) {
  const files = []
  function walk(prefix) {
    for (const entry of readdirSync(join(directory, prefix), { withFileTypes: true })) {
      const { name } = entry
      if (entry.isSymbolicLink()) continue
      if (entry.isDirectory()) {
        if (!name.startsWith('.') && !excluded.test(name)) walk(prefix + name + '/')
      } else if (entry.isFile() && /\.lua$/i.test(name)) files.push(prefix + name)
    }
  }
  if (!lstatSync(directory).isSymbolicLink()) walk('')
  return files.sort().flatMap(file => {
    const buffer = readFileSync(join(directory, file))
    if (isUtf8(buffer)) return scanSource(buffer.toString(), file, declarations)
    return [{ kind: 'dynamic', file, line: 1, column: 1, message: 'Non-UTF-8 Lua preserved without static analysis.' }]
  })
}

// A data-only skin is deliberately narrower than Lua. Never execute an
// addon's script during packaging. Mixed or computed expressions stay in Lua.
function materialLiteral(items, depth = 0) {
  if (depth > 128) return
  if (items.length === 1 && items[0].text === '{' && items[0].closed) {
    const block = items[0], object = Object.create(null), list = []
    for (let i = 0; i < block.items.length; i++) {
      const end = fieldEnd(block, i), row = block.items.slice(i, end)
      if (row[1]?.text === '=') {
        const name = key(row[0]), value = materialLiteral(row.slice(2), depth + 1)
        if (!name || value === undefined || list.length || Object.hasOwn(object, name)) return
        object[name] = value
      } else {
        const value = materialLiteral(row, depth + 1)
        if (value === undefined || Object.keys(object).length) return
        list.push(value)
      }
      i = end
    }
    return list.length ? list : object
  }
  return tokenLiteral(items)
}

export function scanMaterials(source) {
  const items = lex(source).items.filter(t => t.text !== ';')
  const prefix = items.slice(0, -1).map(t => t.text).join(' ')
  if (!/^local [A-Za-z_]\w* , ([A-Za-z_]\w*) = \.\.\. \1 \. Materials =$/.test(prefix)) return
  const value = materialLiteral(items.slice(-1))
  if (value && !Array.isArray(value) && typeof value === 'object') return value
}

// Used by the documentation gate only. Capture direct calls and literal
// option keys without interpreting computed tables or evaluating Lua.
export function documentedCalls(source) {
  const calls=[]
  const owners=new Map([['C','C'],['ui','ui'],['ctx','ui'],['L','L'],['LycheeUI','L'],['LycheeUI2','L'],['UI','L']])
  function visit(group) {
    const tokens=group.items
    for(let i=0;i<tokens.length;i++) {
      const node=tokens[i]
      if(!node.items) continue
      if(node.text==='('&&node.closed&&i>=3) {
        const name=tokens[i-1].text,op=tokens[i-2].text
        let owner=owners.get(tokens[i-3].text)
        if(!owner && i>=5 && owners.get(tokens[i-5].text)==='ui' && tokens[i-4].text==='.' &&
          ['Motion','Client'].includes(tokens[i-3].text)) owner='ui.'+tokens[i-3].text
        if(owner && (op==='.'||op===':') && /^[A-Z]/.test(name) && tokens[i-4]?.text!=='function'){
          const args=[]
          for(let j=0;j<node.items.length;j++) {
            const end=fieldEnd(node,j),arg=node.items[j],keys=[]
            if(arg.text==='{' && end===j+1) {
              for(let n=0;n<arg.items.length;n++) {
                const field=key(arg.items[n]),stop=fieldEnd(arg,n)
                if (field && arg.items[n+1]?.text==='=') {
                  keys.push({field,value:tokenLiteral(arg.items.slice(n+2,stop))})
                }
                n=stop
              }
            }
            args.push(keys)
            j=end
          }
          calls.push({name:owner+op+name,line:node.line,args})
        }
      }
      visit(node)
    }
  }
  visit(lex(source))
  return calls
}
