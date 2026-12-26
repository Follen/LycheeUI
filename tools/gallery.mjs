import {execFileSync} from "node:child_process"
import {writeFileSync,existsSync,readFileSync,mkdirSync} from "node:fs"
import {join} from "node:path"
import assert from "node:assert/strict"
import {stage,session,move,mouse,wheel,wait,key,root} from "./emulator.mjs"
import {interactions} from "./gallery-input.mjs"

const layouts={
 zhCN:{locale:"zhCN",scale:1,viewport:"1280x880",scene:false},
 enUS:{locale:"enUS",scale:1.25,viewport:"1600x1100",scene:true},
 small:{locale:"zhCN",scale:.8,viewport:"1024x704",scene:true}
}
const [which="all",run="all",...only]=process.argv.slice(2)
assert(["all","screens","input"].includes(run))
const plan=which==="all"?Object.keys(layouts):[which]
const catalog=JSON.parse(execFileSync(process.execPath,["tools/agent.mts","components"],{cwd:root,encoding:"utf8",windowsHide:true}))
const out=join(root,"dist","visuals","emulator-"+JSON.parse(readFileSync(join(root,".lock"))).loadVersion)
const quick=process.env.LYCHEE_GALLERY_OUT||out
function replay(addon,name){
 const spec=layouts[name]
 assert(spec,"Select zhCN, enUS, small or all")
 const folder=join(quick,name)
 mkdirSync(folder,{recursive:true})
 session(addon,spec,s=>{
  const file=join(folder,"frames.json")
  const frames=(run!=="all"||only.length)&&existsSync(file)?JSON.parse(readFileSync(file,"utf8")).frames:{}
  const lua=body=>String(s.lua("local g=LycheeGallery;local r=g.refs;"+body)??"").trim()
  const build=lua("local v,b,_,i=GetBuildInfo();return v,b,i,GetLocale(),UIParent:GetEffectiveScale()").split(/\s+/)
  console.log(name,build.join(" "))
  assert.equal(build[3],spec.locale)
  assert(Math.abs(Number(build[4])-spec.scale)<.01)
  const pages=lua("local out={};for i,p in ipairs(g.pages) do out[i]=p.id end;return table.concat(out,',')").split(",")
  for(const page of only) assert(pages.includes(page),page)
  const selected=only.length?only:pages
  const action=(...input)=>s.actions(...input.flat())
  const check=expr=>assert.equal(lua("return ("+expr+") and 'pass' or 'fail'"),"pass",expr)
  let current,members
  function show(page){
   current=page
   const result=lua("g.Show('"+page+"',"+spec.scene+"); return g.Coverage()").split("|")
   assert.equal(result[0],page)
   members=result[1].split(",")
   action(move(10,10),wait(22))
  }
  function shot(state,description){
   const tag=state?current+"-"+state:current
   const hash=s.capture(join(folder,tag+".png"))
   frames[tag]={page:current,state:state||"default",members,description,sha256:hash}
   writeFileSync(file,JSON.stringify({spec,build,frames},null,2)+"\n")
   console.log(name,tag,hash.slice(0,10))
  }
  function point(object,x=.5,y=.5){
   if(Array.isArray(object)) return object.map(v=>Math.round(v*spec.scale))
   const expr=object.startsWith("$")?object.slice(1):"r."+object
   const values=lua("local t=assert("+expr+",'missing "+object+"');local scale=t:GetEffectiveScale();return math.floor((t:GetLeft()+t:GetWidth()*"+x+")*scale+.5),math.floor(UIParent:GetHeight()*UIParent:GetEffectiveScale()-(t:GetTop()-t:GetHeight()*"+y+")*scale+.5)").split(/\s+/).map(Number)
   assert(values.length===2&&values.every(Number.isFinite),object+" "+values)
   return values
  }
  const waitFor=n=>action(wait(n))
  const away=()=>action(move(10,10),wait(15))
  const hover=(ref,...parts)=>action(move(...point(ref,...parts)),wait(15))
  const input=(kind,ref,...parts)=>{
   const p=point(ref,...parts)
   action(move(...p),mouse(kind,...p),wait(kind==="down"?8:12))
  }
  const click=(ref,...parts)=>input("click",ref,...parts)
  const press=(name,ctrl=false)=>action(key("down",name,ctrl),key("up",name,ctrl),wait(10))
  const type=text=>action(...Array.from(text,ch=>({kind:"char_input",text:ch})),wait(10))
  const scroll=(ref,delta)=>{const p=point(ref);action(move(...p),wheel(...p,delta),wait(24))}
  const drag=(from,to)=>{
   const a=point(from),b=point(to)
   const mid=a.map((n,i)=>Math.round((n+b[i])/2))
   action(move(...a),mouse("down",...a),wait(3),move(...mid),wait(8),move(...b),wait(12),mouse("up",...b),wait(16))
  }
  if(run!=="input"){
   const seen=new Set()
   for(const page of selected){
    show(page)
    shot("","Default")
    for(const member of members) seen.add(member)
   }
   if(!only.length){
    const missing=catalog.filter(item=>item.visual&&!seen.has(item.name)).map(i=>i.name)
    assert.deepEqual(missing,[])
    console.log("catalog",catalog.filter(i=>i.visual).length,"visual factories")
   }
  }
  if(run!=="screens"){
   if(run!=="input") s.reload()
   for(const page of selected){
    if(!interactions[page])continue
    show(page)
    try{
     interactions[page]({action,check,lua,waitFor,point,shot,away,hover,input,click,press,type,scroll,drag,show,spec})
    }catch(error){
     console.error(page,error.message)
     process.exitCode=1
     if(process.env.LYCHEE_GALLERY_DIAG) s.capture(join(process.env.LYCHEE_GALLERY_DIAG,page+".png"))
     s.reload()
    }
   }
  }
  s.status()
 })
}
stage("examples/LycheeGallery",addon=>{for(const name of plan) replay(addon,name)})
