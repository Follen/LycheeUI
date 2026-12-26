import { createHash } from 'node:crypto'
import { existsSync, lstatSync, readFileSync, readdirSync } from 'node:fs'
import { join, resolve } from 'node:path'
import { library } from './compile.mjs'
import { zip } from './package.mjs'
import { auditDocs } from './check-docs.mjs'

export const hash = data => createHash('sha256').update(data).digest('hex')
const skillName='lycheeui-addon'
const prefix='skills/'+skillName+'/'
const root=resolve(library)
const required=['LICENSE','SKILL.md','agents/openai.yaml','scripts/new-addon.mjs','assets/Main.lua',
  'references/authoring.md','references/compiler.md','references/english.md','references/verification.md']

function developerFiles(standalone) {
  const files=new Map(standalone)
  const include=name=>files.set(name,readFileSync(join(root,name)))
  function walk(dir,pattern) {
    for (const item of readdirSync(join(root,dir),{withFileTypes:true})) {
      if (item.name.startsWith('.')||['node_modules','dist','build','Libs'].includes(item.name)) continue
      const name=dir+'/'+item.name
      if (item.isDirectory()) walk(name,pattern)
      else if (item.isFile()&&pattern.test(name)) include(name)
    }
  }
  for (const file of ['README.md','README.en.md','API.md','DESIGN.md','CHANGELOG.md','AGENTS.md']) include(file)
  walk('tools',/\.(?:lua|mjs|mts|html)$|^tools\/(?:tsconfig|package|package-lock)\.json$/)
  walk('examples',/\.(?:lua|toc|xml|tga)$|\/lycheeui\.json$/)
  walk(prefix.slice(0,-1),/\.(?:md|mjs|lua|yaml)$|\/LICENSE$/)
  walk('docs',/^docs\/[^/]+\.(?:md|tsv)$|^docs\/experiments\/.+\.(?:lua|mjs|ps1|csv|json|txt)$/)
  walk('docs/screenshots',/\.png$/)
  walk('tests',/\.(?:lua|mjs)$/)
  walk('Assets',/\.(?:mjs|tga)$/)
  return files
}

export function clientTargets(gate) {
  const block=gate.match(/local\s+products\s*=\s*\{([^}]*)\}/)?.[1]??''
  const rows=[...block.matchAll(/\[(\d+)\]\s*=\s*"([a-z-]+)"/g)].map(m=>[m[2],Number(m[1])])
  if (!rows.length || new Set(rows.map(row=>row[1])).size!==rows.length) throw Error('Missing or duplicate Client Gate interfaces')
  return rows
}

export function assertVersion(files,lock) {
  const {version,loadVersion:build}=lock
  function read(path) {
    const bytes=files.get(path)
    if (!bytes) throw Error('Missing delivery file '+path)
    return bytes.toString('utf8').replaceAll('\r\n','\n')
  }
  function expect(path,ok) {
    if (!ok) throw Error('Version or content mismatch in '+path+' (expected LycheeUI '+version+' build '+build+')')
  }
  const targets=clientTargets(read('Runtime/Core/ClientGate.lua'))
  const interfaces=targets.map(([,n])=>n).sort()
  const tag='v'+version
  const release=lock.repository+'/releases/'
  const downloads=['LycheeUI-'+version+'.zip','LycheeUI-'+version+'-embed.zip','LycheeUI-'+version+'-sdk.zip','LycheeUI-'+version+'-bundle.zip',
    'lycheeui-addon-'+version+'.zip','LycheeGallery.zip','SHA256SUMS.txt']
  const toc=read('LycheeUI.toc').match(/^## Interface:\s*([^\n]+)/m)?.[1]??''
  expect('LycheeUI.toc',JSON.stringify(toc.split(',').map(Number).sort())===JSON.stringify(interfaces))
  expect('LycheeUI.toc',read('LycheeUI.toc').includes('## X-License: MIT\n'))
  expect('LICENSE',read('LICENSE').startsWith('MIT License\n\nCopyright (c) '))
  expect(prefix+'LICENSE',read(prefix+'LICENSE')===read('LICENSE'))
  for(const page of ['README.md','README.en.md']) {
    const body=read(page)
    const declared=new Set(body.match(/\b\d{5,6}\b/g))
    const links=new Set([...body.matchAll(/\]\((https:\/\/[^)]+)\)/g)].map(m=>m[1]))
    expect(page,links.has(release+'tag/'+tag) && body.includes('](LICENSE)'))
    for(const file of downloads) expect(page,links.has(release+'download/'+tag+'/'+file))
    expect(page,interfaces.every(id=>declared.has(String(id))))
  }
  for (const path of ['tools/package.json','tools/package-lock.json']) {
    const meta=JSON.parse(read(path))
    const pkg=path.includes('-lock')?meta.packages?.['']:meta
    expect(path,meta.version===version && pkg?.version===version && pkg.license==='MIT')
  }
  const markers={
    'README.md':['# LycheeUI '+version,'加载序号 `'+build+'`'],
    'README.en.md':['# LycheeUI '+version,'load priority `'+build+'`'],
    'docs/agent-guide.md':['LycheeUI '+version+'，加载序号 '+build],
    'docs/agent-guide.en.md':['LycheeUI '+version+', build '+build],
    'API.md':['LycheeUI '+version+' (embed priority '+build+')'],
    'CHANGELOG.md':['## '+version+'（','内部加载序号为 `'+build+'`'],
    'docs/v21.md':[version+'，加载序号 '+build],
    'docs/compiler.md':['LycheeUI '+version+' · Build '+build],
    'docs/compiler-audit.md':['LycheeUI '+version+' · Build '+build],
    'docs/api-index.md':['# LycheeUI '+version+' · API','Build `'+build+'`'],
    'AGENTS.md':['# LycheeUI '+version],
    'examples/quickstart.lua':['assert(L.version >= '+build+')'],
    'examples/teams.lua':['assert(LycheeUI.version >= '+build+')'],
  }
  for (const path of required) {
    read(prefix+path)
    if (path.endsWith('.md')) markers[prefix+path]=['LycheeUI '+version+' · Build '+build]
  }
  for (const [path,expected] of Object.entries(markers)) {
    const text=read(path)
    expect(path,expected.every(marker=>text.includes(marker)))
    for (const [,v] of text.matchAll(/(?:LycheeUI|lycheeui-addon)-(\d+\.\d+\.\d+)(?:-sdk|-embed)?\.zip/g)) expect(path,v===version)
  }
  const skill=read(prefix+'SKILL.md')
  expect(prefix+'SKILL.md',skill.startsWith('---\nname: '+skillName+'\ndescription: ') && skill.includes('\n---\n'))
  expect(prefix+'agents/openai.yaml',read(prefix+'agents/openai.yaml').includes('$'+skillName))
  for (const name of ['tools/build.mjs','tools/agent.mts','tools/compiler.lua','tools/compile.mjs',
    'tools/scan.mjs','tools/materials.mjs','tools/check-docs.mjs','tools/release.mjs','tools/release-options.mjs']) read(name)
}

function checkInstallation(skill,dir) {
  if (!dir) return
  const folder=resolve(dir)
  // Read only the shipped files. A local user's other notes are never packaged.
  for (const [relative,expected] of skill) {
    const path=join(folder,relative)
    if (!existsSync(path)||!lstatSync(path).isFile()||!expected.equals(readFileSync(path)))
      throw Error('Installed Skill differs at '+path+'. Preserve any customizations before synchronizing.')
  }
}

// A consumer can validate an unpacked SDK even without the original ZIPs.
// The source checkout is editable. Only the SDK carries this inventory.
function verifyInventory(sdk,{version,loadVersion}) {
  const name='SDK-MANIFEST.json'
  const path=join(root,name)
  const files=Object.fromEntries([...sdk.keys()].sort().map(key=>[key,hash(sdk.get(key))]))
  const bytes=Buffer.from(JSON.stringify({version,loadVersion,files},null,2)+'\n')
  if (existsSync(path)) {
    const content=readFileSync(path)
    if (!bytes.equals(content)) {
      const old=JSON.parse(content).files??{}
      const changed=[...new Set([...Object.keys(old),...Object.keys(files)])].find(key=>old[key]!==files[key])
      throw Error('Unpacked SDK differs at '+(changed??name))
    }
  }
  sdk.set(name,bytes)
}

export function prepareDelivery(files,manifest,{installed,run=false}={}) {
  const lock=JSON.parse(manifest)
  const standalone=new Map(files)
  standalone.set('.lock',manifest)
  standalone.set('LycheeUI.toc',readFileSync(join(root,'LycheeUI.toc')))
  const sdk=developerFiles(standalone)
  const skill=new Map([...sdk].filter(([path])=>path.startsWith(prefix)).map(([path,b])=>[path.slice(prefix.length),b]))
  assertVersion(sdk,lock)
  checkInstallation(skill,installed)
  verifyInventory(sdk,lock)
  const docs=auditDocs({files:sdk,run})
  if (docs.version!==lock.version || docs.build!==lock.loadVersion) throw Error('SDK and runtime build identifiers differ')
  return {docs,archives:{embed:files,standalone,sdk,skill}}
}

export function encodeDelivery(lock,archives,kinds,out) {
  return kinds.map(kind=>{
    const files=archives[kind]
    const name=kind==='skill'?skillName:lock.library
    const bytes=zip(files,kind==='sdk'?name+'-SDK':name)
    const suffix=kind==='sdk'||kind==='embed'?'-'+kind:''
    const output=join(out,name+'-'+lock.version+suffix+'.zip')
    return {bytes,summary:{kind,output,files:files.size,bytes:bytes.length,sha256:hash(bytes)}}
  })
}

export function checkArtifacts(items) {
  for (const {bytes,summary:{output}} of items) {
    if (!existsSync(output)) throw Error('Missing delivery archive '+output)
    if (!readFileSync(output).equals(bytes)) throw Error('Stale or modified delivery archive '+output)
  }
}
