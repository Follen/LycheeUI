// Documentation is checked against the actual Lua 5.1 catalog, not a second
// handwritten list of constructors. No host add-on code runs during indexing.
import assert from 'node:assert/strict'
import { execFileSync } from 'node:child_process'
import { existsSync, readFileSync, readdirSync, writeFileSync } from 'node:fs'
import { join, posix, resolve } from 'node:path'
import { parseArgs } from 'node:util'
import { library, quote } from './compile.mjs'
import { documentedCalls } from './scan.mjs'
import { checkCommands, runCommands } from './doc-commands.mjs'

const root = resolve(library)
const index = 'docs/api-index.md'
const read = path => readFileSync(join(root, path), 'utf8').replaceAll('\r\n', '\n')
const exec = (app, args, input) => execFileSync(app, args, {
  cwd: root, encoding: 'utf8', windowsHide: true, maxBuffer: 16*1024*1024, input,
})
const code = s => '`' + s + '`'
const sort = (a,b) => a.name < b.name ? -1 : a.name > b.name ? 1 : 0
const sections = [
  ['基础与交互 · Controls', 'Components Widgets Choices Badges'],
  ['布局与样式 · Layout and styling', 'Layouts Responsive Elements Styles'],
  ['媒体与动效 · Media and effects', 'MediaWidgets Glow'],
  ['数据与计时 · Data and time', 'Charts Collections Timers VirtualGrid'],
  ['表单和反馈 · Forms and feedback', 'Settings ColorWheel Feedback Overlays'],
  ['原生控件 · Native controls', 'Native'],
]
const methodGroups = [
  ['库 · Library', /^L[.:]/], ['上下文 · Context', /^ui:/],
  ['动画 · Motion', /^ui\.Motion[.:]/], ['客户端 · Client Gate', /^ui\.Client[.:]/],
]
const link = item => '[' + code(item.signature) + '](../' + item.file + '#L' + item.line + ')'

export function readManuals() {
  const pages = new Map()
  for (const dir of ['', 'docs', 'skills/lycheeui-addon', 'skills/lycheeui-addon/references']) {
    for (const name of readdirSync(join(root,dir)).sort()) {
      if (!name.endsWith('.md')) continue
      const path = posix.join(dir,name)
      pages.set(path,read(path))
    }
  }
  return pages
}

export function apiCatalog() {
  return JSON.parse(exec(process.execPath, ['tools/agent.mts','catalog']))
}

// Verify the independent evidence available for each entry. Wrappers and
// forwarded options also appear in the index but are not inferred by this scan.
export function apiIndex(catalog) {
  const members = catalog.members
  const methods = Object.entries(catalog.methods).map(([name,entry]) =>
    ({name,...entry,signature:name+'('+entry.arguments+')'})).sort(sort)
  const lines = new Map()
  const list = new Set()
  let optionCount=0, directReads=0, optionMembers=0, enums=0
  for (const row of [...members,...methods]) {
    assert.ok(!list.has(row.signature),'duplicate '+row.signature)
    list.add(row.signature)
    if (!lines.has(row.file)) lines.set(row.file,read(row.file).split('\n'))
    const body = lines.get(row.file)
    const match = body[row.line-1]?.match(/\bfunction\s*[^()]*\(([^)]*)\)/)
    assert.ok(match, row.name+' definition moved in '+row.file)
    const args = match[1].split(',').map(v=>v.trim()).filter(Boolean)
    if (row.kind==='widget') args.shift()
    assert.equal(row.arguments,args.join(', '),row.name+' parameters')
    const keys = new Set()
    for (const {key,values} of row.options ?? []) {
      assert.match(key,/^[A-Za-z_]\w*$/,row.name)
      assert.ok(!keys.has(key),row.name+' duplicate option '+key)
      keys.add(key)
      if (values) {
        assert.ok(values.length && values.length===new Set(values).size,row.name+'.'+key+' values')
        enums++
      }
    }
    optionCount+=keys.size
    if (keys.size) optionMembers++
    if (!row.kind) continue
    const param=args.find(a=>/^(options|opts|spec|o)$/.test(a))
    if (!param) continue
    assert.ok(keys.size,row.name+' missing option metadata')
    const block=body.slice(row.line-1,row.lastLine).join('\n').replace(/--[^\n]*/g,'')
    const target=/local\s+o(?:,[\w,]+)?\s*=\s*options\b/.test(block)?'(?:options|o)':param
    const reads=new Set([...block.matchAll(new RegExp('(?<![.:\\w])'+target+'\\.([a-zA-Z]\\w*)','g'))].map(m=>m[1]))
    for (const key of reads) assert.ok(keys.has(key),row.name+' uses undocumented option '+key)
    directReads+=reads.size
  }
  const output=[
    '# LycheeUI '+catalog.version+' · API 索引 / API index',
    '',
    '加载序号 / Build `'+catalog.build+'` · '+members.length+' 个 C 入口 / C entries · '+methods.length+' 个方法 / methods · '+optionCount+' 个选项 / options',
    '',
    '从 [接入指南](agent-guide.md) 或 [English guide](agent-guide.en.md) 开始。点击签名查看实现。`L` 表示库，`ui` 表示 Context，`C` 表示 `ui.C`。用点调用工厂，用冒号调用实例方法。参数顺序来自 Lua 声明，是否可省略、回调及返回值见 [API](../API.md)。',
    '',
    'Select a signature to open its definition. Use `node tools/agent.mts component Button` for one component, `options Button` for its named options and `api ui:Set` for context setters. Listed helpers include low-level methods. Consult the [contracts](../API.md) for defaults and ownership.',
    '',
    '维护 / Maintenance · `node tools/check-docs.mjs --write`',
    '',
  ]
  let n=0
  for (const [title,files] of sections) {
    const group = members.filter(m=>files.split(' ').includes(posix.basename(m.file,'.lua'))).sort(sort)
    n+=group.length
    output.push('## '+title,'','| 签名 / Signature | 选项 / Options |','| --- | --- |')
    for (const row of group) {
      const opts=(row.options??[]).map(o=>code(o.key)+(o.values?' ('+o.values.map(String).join(' / ')+')':''))
      output.push('| '+link(row)+' | '+(opts.join(' · ')||'—')+' |')
    }
    output.push('')
  }
  assert.equal(n,members.length,'Assign new widget modules to an API section')
  let count=0
  for (const [title,pattern] of methodGroups) {
    const group=methods.filter(m=>pattern.test(m.name))
    count+=group.length
    output.push('## '+title,'',...group.map(m=>'- '+link(m)),'')
  }
  assert.equal(count,methods.length,'Assign new API receivers to a section')
  return {text:output.join('\n'),members:members.length,methods:methods.length,optionMembers,optionCount,directReads,enums}
}

function anchors(text) {
  const ids = new Set()
  for (const [,heading] of text.matchAll(/^#{1,6} +(.+?) *#*$/gm)) {
    const slug = heading.toLowerCase().replace(/\[(.*?)\]\(.*?\)/g,'$1').replace(/[^\p{L}\p{M}\p{N}\s_-]/gu,'').replace(/ /g,'-')
    let id=slug,n=0
    while(ids.has(id)) id=slug+'-'+(++n)
    ids.add(id)
  }
  return ids
}

export function checkLinks(pages,files) {
  const known = new Map(), headings=new Map(), lineCounts=new Map()
  const failures=[]
  function exists(name) {
    if (files) return files.has(name) || [...files.keys()].some(key=>key.startsWith(name+'/'))
    let dir=''
    for (const part of name.split('/')) {
      if (!known.has(dir)) known.set(dir,new Set(readdirSync(join(root,dir))))
      if (!known.get(dir).has(part)) return false
      dir=posix.join(dir,part)
    }
    return true
  }
  let links=0,fragments=0
  for (const [file,text] of pages) {
    const body=text.replace(/^```[^\n]*\n[\s\S]*?^```[ \t]*$/gm,'')
    for (const [,href] of body.matchAll(/\[[^\]\n]*\]\(([^)\n]+)\)/g)) {
      if (/^(https?:|mailto:)/i.test(href)) continue
      const [path,frag]=decodeURIComponent(href).split('#')
      const name=path ? posix.join(posix.dirname(file),path).replace(/\/$/,'') : file
      const at=file+' -> '+href
      if (name.startsWith('../') || posix.isAbsolute(path) || !exists(name)) {failures.push(at);continue}
      links++
      if (!frag) continue
      fragments++
      if (/^L\d+$/.test(frag)) {
        if (!lineCounts.has(name)) lineCounts.set(name,(pages.get(name)??read(name)).trimEnd().split('\n').length)
        if (+frag.slice(1)<1 || +frag.slice(1)>lineCounts.get(name)) failures.push(at)
      } else {
        if (!headings.has(name)) headings.set(name,anchors(pages.get(name)??''))
        if (!headings.get(name).has(frag)) failures.push(at)
      }
    }
  }
  assert.equal(failures.length,0,'Broken local links\n'+failures.join('\n'))
  return {links,fragments}
}

export function blocks(text,language) {
  return [...text.matchAll(/^```(\w+)[ \t]*\n([\s\S]*?)^```[ \t]*$/gm)]
    .filter(m=>m[1]===language).map(m=>m[2].trim())
}

// Accept the spellings used by the guides. An autocomplete query can have
// an incomplete prefix. A quoted method elsewhere must actually exist.
function methodRefs(text) {
  const refs=new Set()
  for(const match of text.matchAll(/\b((?:ui|ctx|L|UI|LycheeUI2?)(?:\.Motion|\.Client)?[.:])([A-Z]\w*)\b/g)) {
    const key=match[1].replace(/^ctx/,'ui').replace(/^(UI|LycheeUI2?)/,'L')+match[2]
    if (/^(?:ui\.(?:C|Motion|Client|Theme)|L\.(?:Theme|TextStyles|TypographyAliases))$/.test(key)) continue
    if (text.slice(match.index-4,match.index)==='api ') continue
    refs.add(key)
  }
  return [...refs].sort()
}

export function checkManuals(pages,catalog) {
  const names = new Map(catalog.members.map(m=>[m.name,m]))
  const declarations = new Set(), documentedMethods = new Set()
  const syntax=['assert(_VERSION=="Lua 5.1")']
  let samples=0, configs=0, calls=0, optionUses=0, enumUses=0
  for(const [file,text] of pages) {
    for (const [i,sample] of blocks(text,'lua').entries()) {
      syntax.push('assert(loadstring('+quote(sample)+','+quote('@'+file+'#'+(i+1))+'))')
      samples++
      if (file.endsWith('v1-baseline.md')) continue
      for (const call of documentedCalls(sample)) {
        const row=call.name.startsWith('C.') ? names.get(call.name.slice(2)) : catalog.methods[call.name]
        const at=file+' example '+(i+1)+' line '+call.line+' '+call.name
        assert.ok(row,at+' unknown method or wrong . / :')
        const params=row.arguments ? row.arguments.split(', ') : []
        assert.ok(params.includes('...')||call.args.length<=params.length,at+' too many arguments')
        calls++
        for (const [index,param] of params.entries()) {
          if (!row.options || !/^(options|opts|o|spec)$/.test(param)) continue
          for (const {field,value} of call.args[index]??[]) {
            const option=row.options.find(o=>o.key===field)
            assert.ok(option,at+' unknown option '+field)
            // A host can supply its own recipe and variant names. Those are
            // exercised by the recipe example, outside the built-in catalog.
            const custom=field==='variant' && call.args[index].some(o=>o.field==='recipe')
            if (option.values && value!==undefined && !custom) {
              assert.ok(option.values.includes(value),at+' invalid '+field+' value '+JSON.stringify(value))
              enumUses++
            }
            optionUses++
          }
        }
      }
    }
    for (const config of blocks(text,'json')) {JSON.parse(config);configs++}
    if (file===index || file.endsWith('v1-baseline.md')) continue
    for (const method of methodRefs(text)) {
      assert.ok(Object.hasOwn(catalog.methods,method),file+' unknown method '+method)
      documentedMethods.add(method)
    }
    for (const [,name] of text.matchAll(/\bC\.([A-Z]\w*)\s*\(/g)) {
      if(!names.has(name) && !text.includes('RegisterComponent("'+name+'"')) throw Error(file+' unknown constructor C.'+name)
      declarations.add(name)
    }
  }
  exec(process.env.LUA51||'lua',['-'],syntax.join('\n'))
  for (const base of ['README','docs/agent-guide']) {
    const zh=pages.get(base+'.md'),en=pages.get(base+'.en.md')
    for (const language of ['lua','toc','powershell','sh']) {
      const source = blocks(zh,language).join('\n\n')
      assert.equal(source,blocks(en,language).join('\n\n'),base+' bilingual '+language)
      if (language==='lua') assert.equal(source,read(base==='README'?'examples/quickstart.lua':'examples/teams.lua').trim(),base+' sample')
    }
    const calls = text => [...new Set([...text.matchAll(/\bC\.([A-Z]\w*)\b/g)].map(m=>m[1]))].sort()
    assert.deepEqual(calls(zh),calls(en),base+' bilingual C references')
    assert.deepEqual(methodRefs(zh),methodRefs(en),base+' bilingual method references')
    for (const text of [zh,en]) {
      assert.ok(text.includes('api-index.md') && text.includes('compiler.md'),base+' missing developer link')
      for (const [,name,args] of text.matchAll(/^\| `C\.(\w+)\(([^)]*)\)` \|/gm)) {
        assert.equal(args.replaceAll(' ',''),names.get(name)?.arguments.replaceAll(' ',''),base+' C.'+name+' signature')
      }
    }
  }
  const ref='skills/lycheeui-addon/references/'
  assert.equal(blocks(pages.get(ref+'authoring.md'),'lua').at(-1),blocks(pages.get(ref+'english.md'),'lua').at(-1),'bilingual Skill sample')
  const cn=[pages.get('skills/lycheeui-addon/SKILL.md'),...['authoring','compiler','verification'].map(n=>pages.get(ref+n+'.md'))].join('\n')
  for(const key of ['liveTokens','SetTokens','ResetTokens','SetMaterial','materials','skin','SDK','--preflight','--installed-skill','--strict','--standalone','--mode','auto','static','dynamic','120107']) {
    assert.ok(cn.includes(key) && pages.get(ref+'english.md').includes(key),'bilingual Skill coverage missing '+key)
  }
  return {samples,configs,calls,optionUses,enumUses,manualConstructors:declarations.size,manualMethods:documentedMethods.size}
}

export function auditDocs({write=false,run=false,files}={}) {
  const catalog=apiCatalog()
  const {text,...api}=apiIndex(catalog)
  if(write) writeFileSync(join(root,index),text)
  if(!existsSync(join(root,index)) || read(index)!==text) throw Error('API index drift. Run node tools/check-docs.mjs --write and review the changes.')
  const pages=readManuals()
  const links=checkLinks(pages,files)
  const manual=checkManuals(pages,catalog)
  const commands=checkCommands(pages)
  const report={version:catalog.version,build:catalog.build,pages:pages.size,...api,...links,...manual,commands:commands.length}
  if (run) {
    report.executedCommands=runCommands(commands)
    const log=exec(process.execPath,['--test','--test-reporter=spec','tests/manuals.test.mjs','tests/examples.test.mjs','tests/evidence.test.mjs'])
    report.exampleSuites=Number(log.match(/pass (\d+)/)?.[1])
    assert.ok(report.exampleSuites>0)
  }
  return report
}
if (import.meta.main) {
  const {values}=parseArgs({options:{write:{type:'boolean'},run:{type:'boolean'}}})
  console.log(JSON.stringify(auditDocs(values)))
}
