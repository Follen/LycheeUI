// Read-only. Accept the checkout or an extracted directory with its own .lock.
import assert from "node:assert/strict"
import {createHash} from "node:crypto"
import {readFileSync,readdirSync} from "node:fs"
import {join,resolve} from "node:path"
import {fileURLToPath} from "node:url"
const dir=process.argv[2]?resolve(process.argv[2]):fileURLToPath(new URL("..",import.meta.url))
const read=file=>readFileSync(join(dir,file),"utf8")
const lock=JSON.parse(process.argv[3]?readFileSync(resolve(process.argv[3]),"utf8"):read(".lock"))
assert.equal(lock.status,"frozen")
if (lock.tag != null) assert.equal(lock.tag,"v"+lock.version,"tag does not match frozen runtime")
const toc=read("LycheeUI.toc")
assert.equal(toc.match(/^## Version:\s*([^\r\n]+)/m)?.[1],lock.version)
assert.equal(Number(read("Runtime/Core/Core.lua").match(/local VERSION=(\d+)/)?.[1]),lock.loadVersion)
assert.equal(read("Runtime/Core/Publish.lua").match(/Library.versionString="([^"]+)"/)?.[1],lock.version)
const files=[...read("embeds.xml").matchAll(/<Script file="([^"]+)"/g)].map(m=>m[1])
assert.equal(files[0],"Runtime/Core/Core.lua")
assert.equal(files.at(-1),"Runtime/Core/Publish.lua")
const modules=readdirSync(join(dir,"Runtime"),{recursive:true}).filter(name=>name.endsWith(".lua")).map(name=>"Runtime/"+name.replaceAll("\\","/"))
assert.deepEqual([...files].sort(),modules.sort(),"runtime tree differs from the load order")
const media=readdirSync(join(dir,"Media")).filter(n=>n.endsWith(".tga")).map(n=>"Media/"+n)
const expected=["embeds.xml",...files,...media]
assert.equal(new Set(expected).size,expected.length,"duplicate runtime entry")
assert.deepEqual(lock.runtimeFiles.map(e=>e.path).sort(),expected.sort(),"manifest drift")
for(const entry of lock.runtimeFiles){
 assert.match(entry.path,/^(?:Runtime\/[A-Za-z]+\/[A-Za-z0-9_-]+\.lua|Media\/[A-Za-z0-9_-]+\.tga|embeds\.xml)$/)
 const bytes=readFileSync(join(dir,entry.path))
 if(!entry.path.endsWith(".tga"))assert(!bytes.includes(13),"expected LF in "+entry.path)
 assert.equal(createHash("sha256").update(bytes).digest("hex"),entry.sha256,entry.path)
}
console.log("Verified %s | %d Lua | %d TGA | %d hashes",lock.version,files.length,media.length,expected.length)
