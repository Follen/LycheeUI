import { test } from 'node:test'
import assert from 'node:assert/strict'
import { readFileSync, readdirSync } from 'node:fs'
import { execFileSync } from 'node:child_process'
import { join } from 'node:path'
import { scanMaterials } from '../tools/scan.mjs'
import { compileMaterials, decodeTga, encodeTga } from '../tools/materials.mjs'

const folder = 'examples/StudioKit'
const make = () => new Map(['Materials.lua', 'Main.lua', 'Art/Card.tga',
  ...readdirSync(folder+'/Swatches').map(s=>'Swatches/'+s)].map(path=>[path,readFileSync(join(folder,path))]))
const read = m => m.get('Materials.lua').toString()
const apply = (m, mode='static') => compileMaterials(folder,'StudioKit',m,mode,{})
const replace = (m, old, value) => {
  const text=read(m).replace(old,value)
  assert.notEqual(text,read(m))
  m.set('Materials.lua',Buffer.from(text))
}
test('only a literal namespaced material table can replace a script', () => {
  const m = make()
  const text = read(m)
  const raw = scanMaterials(text)
  assert.equal(raw.Button.states['selected:hover'].surface,'@haze')
  assert.equal(raw.assets.frost.tint,false)
  for (const input of [text+'\nreturn ns',text.replace('16,16','field(),16'),text.replace('@satin"', '@" .. name'),
    'local _,n=...; other.Materials={}', 'local _,ns=...;ns.Materials={a=1,a=2}']) assert.equal(scanMaterials(input),undefined)
  replace(m,'@satin"','@" .. name')
  const old=read(m)
  assert.match(apply(m).reason,/dynamic/)
  assert.equal(read(m),old)
  assert.equal(m.size,12)
})
test('BGRA, bottom/top/right origins, alpha, RLE and invalid headers', () => {
  const raw = Buffer.from([1,2,3,0,4,5,6,250,7,8,9,255,10,11,12,13])
  const tga = encodeTga(2,2,raw)
  assert.deepEqual(decodeTga(tga,'four').data,raw)
  const head = Buffer.from(tga.subarray(0,18))
  head[2]=10;head[16]=24;head[17]=48
  const payload = Buffer.concat([head,Buffer.from([0x81,10,20,30,1,1,2,3,4,5,6])])
  assert.deepEqual([...decodeTga(payload,'mixed').data],[10,20,30,255,10,20,30,255,4,5,6,255,1,2,3,255])
  for(const [i,v] of [[12,3],[2,1],[16,16],[17,5],[17,128]]) {
    const bad = Buffer.from(tga);bad[i]=v
    assert.throws(()=>decodeTga(bad,'bad'),/Materials/)
  }
  assert.throws(()=>decodeTga(payload.subarray(0,-1),'short'),/truncated/)
  assert.throws(()=>decodeTga(tga.subarray(0,19),'short'),/truncated/)
})
test('static and auto preserve the source contract, extrude two pixels and isolate aliases', () => {
  const m=make(), original=read(m)
  assert.equal(apply(m,'dynamic').compiled,false)
  assert.equal(read(m),original)
  const info=apply(m,'auto')
  assert.equal(info.removed.length,9)
  assert.equal(info.atlas.images,9)
  assert.equal(info.atlas.width,128)
  assert.ok(m.has('Art/Card.tga'))
  assert.match(read(m),/_routes=/)
  assert.match(read(m),/spriteId=/)
  assert.match(read(m),/grid=/)
  const atlas=decodeTga(m.get(info.atlas.path),'atlas')
  const base=decodeTga(make().get('Swatches/Satin.tga'),'satin')
  for(let y=-2;y<34;y++)for(let x=-2;x<34;x++){
    const at=((y+2)*atlas.w+x+2)*4
    const clamp=x=>Math.min(31,Math.max(0,x))
    assert.equal(atlas.data.readUInt32LE(at),base.data.readUInt32LE((clamp(y)*32+clamp(x))*4))
  }
  const data=make()
  replace(data,'satin = {','twin = {file=1234}, third = {file=1234}, satin = {')
  const raw=read(data)
  const report=apply(data)
  assert.equal(report.pooled,info.pooled+1)
  const verify=`
local S=dofile("tests/stubs.lua");S.Install()
local ns={};local L=dofile("tests/load.lua")("StudioKit",ns)
local function before(...)
${raw}
end
local function after(...)
${read(data)}
end
local function build(fn)
 fn("StudioKit",ns)
 local ui=L:CreateContext({materials=ns.Materials,liveTokens=true})
 local b=ui.C.Button(UIParent,"A",96)
 return ui,b
end
local a,b=build(before)
local c,d=build(after)
for code=0,15 do
 a:SetMaterialState(b,code);c:SetMaterialState(d,code)
 assert(select(4,a:GetMaterial(b,"surface"))==select(4,c:GetMaterial(d,"surface")))
end
c:SetMaterial(d,"surface","@twin")
c:SetMaterials({assets={third=5678}})
assert(c:GetMaterial(d,"surface")==1234)
c:SetMaterials({assets={twin=6789}})
assert(c:GetMaterial(d,"surface")==6789)
c:SetMaterial(d,"surface",nil)
assert(select(4,c:GetMaterial(d,"surface"))==select(4,a:GetMaterial(b,"surface")))
for _,pair in ipairs({{a,b},{c,d}}) do
 local u,host=unpack(pair)
 u:SetMaterialState(host,0)
 u:SetMaterials({assets={silk={file=130871}}})
 assert(u:GetMaterial(host,"surface")==130871)
 u:SetMaterials({assets={silk={file=130870,uv={.1,.8,0,1}}}})
 assert(u:GetMaterial(host,"surface")==130870)
end
`
  execFileSync(process.env.LUA51||'lua',['-'],{input:verify,windowsHide:true})
})
test('private resources are retained when access is dynamic, special or external', () => {
  for(const code of ['t:SetTexture(path)', 'local v="foo"..key', 'local v="a.tga"','local v="Swatches/"','local p=table.concat({part,name})','local folder="Swatches"']) {
    const m=make();m.set('extra.lua',Buffer.from(code))
    assert.equal(apply(m).removed.length,0)
    assert.ok(m.has('Swatches/Silk.tga'))
  }
  const ambiguous=make()
  ambiguous.get('Swatches/Silk.tga')[17]=32
  assert.equal(apply(ambiguous).atlas.images,8)
  assert.ok(ambiguous.has('Swatches/Silk.tga'))
  const m=make()
  replace(m,'silk = {','silk = {tile=true,')
  replace(m,'grain = {','grain = {pack=false,')
  replace(m,'haze = {','haze = {uv={0,1,0,.5},')
  replace(m,'ink = {','foreign = {file="Interface/AddOns/Other/Any.tga"}, ink = {')
  const info=apply(m)
  assert.equal(info.atlas.images,6)
  for(const f of ['Silk','Grain','Haze'])assert.ok(m.has('Swatches/'+f+'.tga'))
  assert.match(read(m),/Other\/Any/)
})
test('missing files, invalid states, formats, UV and slice geometry fail at build time', () => {
  for(const [old,value,why] of [['Satin.tga','Lost.tga',/missing/],['satin = {','satin = {uv={0,1,1,1},',/UV/],
    ['64,64,16,16','64,64,32,32',/nine-slice/],['64,64,16,16','128,64,16,16',/expected/],
    ['hover={','invalid={',/invalid state/],['@haze','@lost',/unknown asset/],
    ['Button = {','Button = {typo=1,',/unknown slot/],['satin = {','satin = {format="arc",',/expected/]]) {
    const m=make()
    replace(m,old,value)
    assert.throws(()=>apply(m),why)
  }
})

function materialFile(body) {
  return new Map([['Materials.lua',Buffer.from('local _,ns=...; ns.Materials='+body)]])
}

test('static output keeps numeric-looking aliases, Lua keywords and explicit clears in patches', () => {
  const m=materialFile(`{assets={["001"]=42,["end"]=43,file=44,states=45},
    Button={surface="@001",hover=false,states={selected=false,hover={surface=false},pressed={surface="@end"}}},
    IconButton=false,Panel={states=false}}`)
  const original=read(m)
  const info=apply(m)
  assert.equal(info.pooled,4)
  const code=`
local S=dofile("tests/stubs.lua");S.Install()
local L=dofile("tests/load.lua")("Aliases",{})
local function verify(fn)
 local ns={};fn("Host",ns)
 local p=ns.Materials
 assert(p.assets["001"] and not p.assets[1] and p.assets.file and p.assets.states)
 assert(p.Button.hover==false and p.IconButton==false and p.Panel.states==false)
 local ctx=L:CreateContext({materials={Button={surface=11,hover=12,states={selected={surface=13},hover={surface=14}}},IconButton={surface=15}}})
 ctx:SetMaterials(p)
 local b=ctx.C.Button(UIParent,"Switch",112)
 local function file() local f=ctx:GetMaterial(b,"surface");return f end
 assert(file()==42)
 b:SetActive(true);assert(file()==42)
 b:Fire("OnEnter");assert(file()==42)
 b:Fire("OnMouseDown","LeftButton");assert(file()==43)
end
verify(function(...) ${original} end)
verify(function(...) ${read(m)} end)
`
  execFileSync(process.env.LUA51||'lua',['-'],{input:code,windowsHide:true})
})

test('Lua truthiness, exponent notation and invalid material geometry agree at the data boundary', () => {
  const m=materialFile('{Button={surface={file=100,uv={0,1e+0,.25,9.75e-1}}}}')
  assert.equal(apply(m).compiled,true)
  assert.match(read(m),/0,1,0.25,0.975/)
  for(const [body,why] of [
    ['file=1,uv=0',/UV/], ['file=1,uv=""',/UV/], ['file=1,uv={0,1,0,1.01e0}',/UV/],
    ['file=1,slice=0',/slice/], ['file=1,slice=""',/slice/], ['sprite=""',/sprite/],
    ['sprite=true',/sprite/], ['file=1,format=""',/format/],
    ['file=1,tint=""',/tint/], ['file=1,uv={0,1,-.1,.25}',/UV/],
  ]){
    const files=materialFile('{Button={surface={'+body+'}}}')
    const original=read(files)
    assert.throws(()=>apply(files),why)
    assert.equal(read(files),original)
  }
  for (const body of ['file=1,uv=false,slice=false','file=1,sprite=false','sprite="check",file=false']) {
    assert.equal(apply(materialFile('{Button={surface={'+body+'}}}')).compiled,true)
  }
  for (const body of ['file=false,sprite=false','file=1,sprite="check"']) {
    assert.throws(()=>apply(materialFile('{Button={surface={'+body+'}}}')),/file or sprite/)
  }
  for (const bad of ['0','""','true','{checked={surface=1},selected={surface=2}}'])
    assert.throws(()=>apply(materialFile('{Button={states='+bad+'}}')),/state/)
})
