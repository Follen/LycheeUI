import {execFileSync} from "node:child_process"
import {existsSync, mkdtempSync, realpathSync, rmSync, mkdirSync, readFileSync} from "node:fs"
import {tmpdir} from "node:os"
import {dirname, join, resolve, basename} from "node:path"
import {fileURLToPath} from "node:url"
import {randomUUID,createHash} from "node:crypto"
import assert from "node:assert/strict"

export const root = fileURLToPath(new URL("../",import.meta.url))
const execute=(exe,args)=>execFileSync(exe,args,{cwd:root,encoding:"utf8",maxBuffer:32*1024*1024,windowsHide:true})
function locate() {
  if(process.env.LYCHEEDEV_CLI) return process.env.LYCHEEDEV_CLI
  if(process.platform!=="win32") return "lycheedev"
  const paths=execute("where.exe",["lycheedev"]).trim().split(/\r?\n/)
  for(const path of paths){
    if(path.endsWith(".exe")) return path
    const cli=join(dirname(path),"node_modules","lycheedev","bin","lycheedev.mjs")
    if(existsSync(cli)) return cli
  }
  throw Error("Set LYCHEEDEV_CLI to the lycheedev executable or its .mjs entry.")
}
let cli
export function lychee(...args) {
  cli ??= locate()
  const input=args.map(String)
  let output
  try { output=/\.m?js$/i.test(cli)?execute(process.execPath,[cli,...input]):execute(cli,input) }
  catch(err){throw Error(err.stdout||err.stderr||err.message)}
  const reply=JSON.parse(output)
  if(!reply.ok) throw Error(JSON.stringify(reply.error))
  return reply.data
}
function call(...args) {
  const data=lychee("emulate",...args)
  const errors=data.receipt?.lua_errors||data.lua_errors||[]
  if(errors.length) throw Error(JSON.stringify(errors))
  return data
}
export function stage(source,task,mode="dynamic"){
  const parent=realpathSync(tmpdir())
  const work=mkdtempSync(join(parent,"lycheeui-"))
  try {
    const zip=join(work,"sample.zip")
    execute(process.execPath,["tools/build.mjs",source,"--mode",mode,"--out",zip])
    execute("tar",["-xf",zip,"-C",work])
    return task(join(work,basename(source)))
  } finally {
    const check=realpathSync(work)
    assert.equal(dirname(check),parent)
    assert.equal(check,work)
    rmSync(check,{recursive:true})
  }
}
export const wait=frames=>({op:"step_frames",frames})
export const move=(x,y)=>({kind:"mouse_move",x,y})
export const mouse=(kind,x,y,button="left")=>({kind:"mouse_"+kind,x,y,button})
export const key=(kind,key,ctrl=false,shift=false,alt=false)=>({kind:"key_"+kind,key,ctrl,shift,alt})
export const wheel=(x,y,delta)=>({kind:"mouse_wheel",x,y,delta})
export function session(addon,{locale="zhCN",scale=1,viewport="1280x880"}={},task){
  const id="lui-"+randomUUID().slice(0,12)
  const command=(action,...args)=>call(action,"--session",id,...args)
  const addons=Array.isArray(addon)?addon:[addon]
  const result=command("start",...addons.flatMap(path=>["--addon",path]),"--adapter","warp","--viewport",viewport,
    "--ui-scale",scale,"--locale",locale,"--blizzard-ui","minimal")
  try {
    const apply=(key,data)=>command("apply","--request-id",randomUUID(),key,...data===undefined?[]:[data])
    const lua=code=>apply("--eval",code).eval_result
    const status=()=>{
      const data=command("inspect","--kind","status").payload
      assert.equal(data.lua_error_count,0)
      return data
    }
    const actions=(...list)=>apply("--actions-json",JSON.stringify(list.map(input=>input.op?input:{op:"dispatch_input",input})))
    const reload=()=>apply("--reload")
    function capture(path) {
      const file=resolve(root,path)
      mkdirSync(dirname(file),{recursive:true})
      const data=command("screenshot","--out",file)
      assert.deepEqual(data.manifest.missing_assets||[],[])
      return createHash("sha256").update(readFileSync(file)).digest("hex")
    }
    return task({lua,actions,reload,status,capture,result,id})
  } finally {
    command("stop")
  }
}
