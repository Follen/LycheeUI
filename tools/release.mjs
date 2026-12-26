import { execFileSync, spawnSync } from 'node:child_process'
import { existsSync, readFileSync, writeFileSync, renameSync, rmSync } from 'node:fs'
import { join, resolve } from 'node:path'
import { parseRelease } from './release-options.mjs'
import { library } from './compile.mjs'
import { addLibrary, runtimeFiles, saveZip } from './package.mjs'
import { checkArtifacts, encodeDelivery, hash, prepareDelivery } from './delivery.mjs'

const { values } = parseRelease(process.argv.slice(2))
const out = resolve(values.out ?? join(library, 'dist'))
const path = join(library, '.lock')
const frozen = readFileSync(path)
const lock = JSON.parse(frozen)
const files = new Map()
addLibrary(files, '')
// Reserve stdout for JSON. The snapshot CLI also prints a human summary when run on its own.
const check = manifest => execFileSync(process.execPath,
  [join(library, 'tests/verify_snapshot.mjs'), library, manifest], { stdio: ['ignore','ignore','inherit'], windowsHide: true })

function freeze() {
  const entries = runtimeFiles()
  const count = ext => entries.filter(name => name.endsWith(ext)).length
  const build = Number(files.get('Runtime/Core/Core.lua').toString().match(/local VERSION=(\d+)/)?.[1])
  const version = files.get('Runtime/Core/Publish.lua').toString().match(/Library.versionString="([^"]+)"/)?.[1]
  if (lock.status !== 'frozen' || !version || !Number.isSafeInteger(build) || build < lock.loadVersion ||
      (lock.tag && (version === lock.version || build === lock.loadVersion))) {
    throw Error('A tagged runtime needs a new version and a higher load priority before freezing')
  }
  if (values.tag && values.tag !== 'v' + version) throw Error('Tag does not match runtime version ' + version)
  if (lock.tag && existsSync(join(library, '.git'))) {
    const ref = spawnSync('git', ['rev-parse', '--verify', 'refs/tags/' + lock.tag + '^{commit}'],
      {cwd:library,encoding:'utf8',windowsHide:true})
    // An extracted SDK or shallow checkout need not contain the previous tag.
    lock.baseCommit = ref.status === 0 ? ref.stdout.trim() : null
    lock.baseTag = lock.tag
  }
  lock.frozenOn = new Date().toLocaleDateString('sv-SE')
  lock.tag = values.tag ?? null
  lock.version = version
  lock.loadVersion = build
  const label = lock.tag ?? (version + ' 本地冻结版')
  lock.note = `${label}（内部加载序号 ${build}）。${count('.lua')} 个 Lua 模块、嵌入清单和 ${count('.tga')} 个通用 TGA 已按 SHA-256 固定。Client Gate 隔离客户端能力，产品素材由各插件提供。`
  lock.runtimeFiles = entries.map(path => ({ path, sha256: hash(files.get(path)) }))
  return Buffer.from(JSON.stringify(lock, null, 2) + '\n')
}

const manifest = values.freeze ? freeze() : frozen
const candidate = path + '.' + process.pid + '.tmp'
if (values.freeze) writeFileSync(candidate,manifest,{flag:'wx'})
try {
  check(values.freeze ? candidate : path)
  const {archives,docs} = prepareDelivery(files,manifest,{installed:values['installed-skill'],run:values.all})
  const kinds = values.check || values.all ? ['embed','standalone','sdk','skill']
    : values.sdk ? ['sdk'] : values.skill ? ['skill'] : values.preflight ? [] : ['embed','standalone']
  // Complete the entire preflight and encode every requested archive before
  // touching any previous delivery. Verification never repairs a stale file.
  const results = encodeDelivery(lock,archives,kinds,out)
  if (values.check) checkArtifacts(results)
  if (values.freeze) renameSync(candidate,path)
  for (const {bytes,summary} of results) {
    if (!values.check) saveZip(summary.output,bytes)
    console.log(JSON.stringify(summary))
  }
  if (values.all || values.check || values.preflight) console.log(JSON.stringify({
    checked:true, runtimeFiles:lock.runtimeFiles.length, docs, installedSkill:values['installed-skill'] ? archives.skill.size : undefined,
  }))
} finally {
  if (values.freeze) rmSync(candidate,{force:true})
}
