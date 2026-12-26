// Inspect shipped command examples as data. Never pass Markdown to a shell.
import assert from 'node:assert/strict'
import { execFileSync } from 'node:child_process'
import { existsSync, mkdtempSync, readFileSync, realpathSync, rmSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { dirname, join, resolve } from 'node:path'
import { parseArgs } from 'node:util'
import { library } from './compile.mjs'
import { parseRelease } from './release-options.mjs'

const root=resolve(library)
const starter='skills/lycheeui-addon/scripts/new-addon.mjs'
const options={
  'tools/agent.mts': ['addon','target','out','strict'],
  'tools/build.mjs': ['mode','out','strict'],
  'tools/release.mjs': [],
  'tools/check-docs.mjs': ['write','run'],
  'tools/verify-release.mjs': ['clients','emulator','bundle'],
  [starter]: ['library','standalone','interface','help'],
}
const strings=new Set(['addon','target','out','mode','library','interface'])
const help=readFileSync(join(root,'tools/agent.mts'),'utf8')
const verbs=new Set(['help',...[...help.matchAll(/case '(\w+)'|command === '(\w+)'/g)].map(m=>m[1]??m[2])])
const argsOf=line=>[...line.matchAll(/"([^"]*)"|'([^']*)'|([^\s"']+)/g)].map(m=>m[1]??m[2]??m[3])
const normalize = word=>word.replace(/^\$(?:[Ll]ib|[Ss]dk)\//,'')
  .replace(/^\$[Ss]kill\//,'skills/lycheeui-addon/').replace(/^\$Starter$/,starter)

export function checkCommands(pages) {
  const found=new Map()
  for (const [file,text] of pages) {
    const lines=[]
    for (const [,body] of text.matchAll(/^```(?:sh|powershell|bash)[ \t]*\n([\s\S]*?)^```[ \t]*$/gm)) {
      for (const line of body.split('\n')) {
        const match=line.match(/^\s*(?:\$\w+\s*=\s*)?node\s+(.+?)\s*(?:&&)?\s*$/)
        if (match) lines.push(match[1])
      }
    }
    for (const [,command] of text.matchAll(/`node ([^`\n]+)`/g)) lines.push(command.trim())
    for (const line of lines) {
      const [path,...argv]=argsOf(line)
      const tool=normalize(path)
      if (tool==='--test' || tool==='--version') continue
      if (!Object.hasOwn(options,tool)) {
        assert.ok(/^(tools|docs\/experiments|tests|Assets)\/.+\.m[jt]s$/.test(tool)
          && !tool.includes('..') && existsSync(join(root,tool)),file+' missing script '+tool)
        continue
      }
      const args=argv.map(normalize)
      const schema=Object.fromEntries(options[tool].map(name=>[name,{type:strings.has(name)?'string':'boolean'}]))
      let parsed
      try { parsed=tool==='tools/release.mjs' ? parseRelease(args) : parseArgs({args,options:schema,allowPositionals:true}) }
      catch (e) { throw Error(file+' '+line+' '+e.message) }
      const {positionals,values}=parsed
      const at=file+' '+line
      if (tool==='tools/agent.mts') {
        const [verb,arg]=positionals
        assert.ok(verbs.has(verb),at+' unknown query')
        if (values.out) assert.ok(verb==='snippets' && values.out.endsWith('.code-snippets'),at+' invalid snippet path')
        if (['options','component','token','inspect','skin','check'].includes(verb))
          assert.ok(arg || values.addon && ['check','skin'].includes(verb),at+' missing argument')
      } else if (tool==='tools/build.mjs') {
        assert.equal(positionals.length,1,at)
        if (values.mode) assert.match(values.mode,/^(auto|dynamic|static|\$Mode)$/,at)
        if (values.out) assert.match(values.out,/\.zip$|^\$Zip$/i,at+' invalid ZIP path')
      } else if (tool===starter) {
        assert.ok(values.help || positionals.length===1 && values.interface && Boolean(values.library)!==Boolean(values.standalone),at)
      } else assert.equal(positionals.length,0,at)
      const entry={tool,positionals,values}
      found.set(JSON.stringify(entry),entry)
    }
  }
  return [...found.values()]
}

// Exercise the developer-facing queries and build commands in isolation.
// Packaging itself is tested separately so a release cannot call itself.
export function runCommands(commands) {
  const parent=realpathSync(tmpdir()),tmp=mkdtempSync(join(parent,'lychee-cli-'))
  const run=(...args)=>execFileSync(process.execPath,args,{cwd:root,encoding:'utf8',maxBuffer:24*1024*1024,windowsHide:true})
  const kit=join(tmp,'TrailKit')
  const map=value=>{
    if (/^(?:\$(?:addon|Addon)|\.\.\/(?:MyAddon|TrailKit)|<addon-dir>)$/.test(value)) return kit
    if (value==='<name>') return 'Button'
    return value
  }
  let checks=0
  try {
    run(starter,kit,'--library','.','--interface','120107')
    for (const {tool,positionals,values} of commands) {
      const args=positionals.map(map)
      if (tool===starter) {
        if (values.help) run(tool,'--help')
        else {
          const input=values.standalone?['--standalone']:['--library','.']
          run(tool,join(tmp,'NewKit'+checks),'--interface',values.interface,...input)
        }
      } else if (tool==='tools/agent.mts'||tool==='tools/build.mjs') {
        const build=tool.endsWith('build.mjs')
        const output=join(tmp,'test'+checks+(build?'.zip':'.code-snippets'))
        if (build || ['skin','check'].includes(args[0])) {
          const path=args[build?0:1]??map(values.addon)
          assert.ok(path===kit || /^examples\/\w+$/.test(path),'Use a test addon in the command example')
        }
        if (values.addon) assert.ok(map(values.addon)===kit || /^examples\/\w+$/.test(values.addon))
        for (const [key,value] of Object.entries(values)) {
          if (key==='out') continue
          args.push('--'+key)
          if (value!==true) args.push(value==='$Mode'?'auto':map(value))
        }
        if (build||args[0]==='snippets') args.push('--out',output)
        const report=JSON.parse(run(tool,...args))
        if (build) {
          assert.ok(existsSync(output) && report.zipBytes>0)
          if (values.mode==='dynamic') assert.equal(report.compiled,0)
        } else {
          if (Array.isArray(report)) assert.ok(report.length,tool+' '+args.join(' ')+' returned no entries')
          if (args[0]==='check') assert.equal(report.ok,true)
          if (args[0]==='snippets') assert.ok(Object.keys(JSON.parse(readFileSync(output))).length>0)
          if (args[0]==='inspect') assert.ok(!report.error,report.error)
        }
      } else continue
      checks++
    }
    return checks
  } finally {
    if(realpathSync(tmp)!==tmp || dirname(tmp)!==parent) throw Error('Unexpected temp path')
    rmSync(tmp,{recursive:true,force:true})
  }
}
