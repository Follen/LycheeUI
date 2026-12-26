import assert from 'node:assert/strict'
import { test } from 'node:test'
import { execFileSync } from 'node:child_process'
import { tmpdir } from 'node:os'
import { dirname, join } from 'node:path'
import { mkdirSync, mkdtempSync, readFileSync, realpathSync, rmSync, writeFileSync } from 'node:fs'
import { scanSource, scanMaterials } from '../tools/scan.mjs'
import { compileMaterials, decodeTga, encodeTga } from '../tools/materials.mjs'
import { buildAddon } from '../tools/build.mjs'

function generator(state) {
  return n => {
    state^=state<<13;state^=state>>>17;state^=state<<5
    return (state>>>0)%n
  }
}
const seed=0x5120cafe
const lua=process.env.LUA51||'lua'
function temp(t) {
  const root=realpathSync(tmpdir())
  const dir=mkdtempSync(join(root,'lychee-random-'))
  t.after(()=>{
    assert.equal(dirname(realpathSync(dir)),root)
    assert.equal(realpathSync(dir),dir)
    rmSync(dir,{recursive:true,force:true})
  })
  return dir
}

test('seed 5120cafe | 1024 strings, comments and arrays match real Lua 5.1 byte for byte',()=>{
  const next=generator(seed)
  const tokens=['hover:bg-accent','w-24','label-content','h-32','selected:bg-card','荔枝','[a]','end','..','{}','--','row.alpha']
  function literal(part) {
    switch(next(6)) {
      case 0:return "'"+part+"'"
      case 1:return '"'+Array.from(Buffer.from(part),b=>'\\'+String(b).padStart(3,'0')).join('')+'"'
      case 2:return '[==[\r\n'+part+']==]'
      case 3:return '("'+part+'")'
      case 4:return '("'+part+'" --[==[ {classes="wrong"} ]==] .. "")'
      default:return '"'+part+'"'
    }
  }
  const source=[]
  for(let i=0;i<1024;i++) {
    const words=Array.from({length:1+next(5)},()=>tokens[next(tokens.length)])
    const expression=next(2)?'{'+words.map(literal).join(next(2)?';':',')+',}':
      words.map(literal).join(next(2)?' .. " " .. ':' .. "\\032" .. ')
    const field=next(2)?'classes':'["classes"]'
    source.push(next(2)?'C.Classes(t,'+expression+')':'use({'+field+'='+expression+'})')
  }
  const input=source.join('\r\n')
  const actual=scanSource(input)
  assert.equal(actual.length,source.length)
  // Execute only the trusted strings generated above. Never run the project being scanned.
  const oracle=`
local function use(t)
 local s=t.classes
 if type(s)=="table" then s=table.concat(s," ") end
 for i=1,#s do io.write(string.format("%02x",s:byte(i))) end
 io.write("\\n")
end
local C={Classes=function(_,s) use({classes=s}) end}
`
  const expected=execFileSync(lua,['-'],{input:oracle+input,encoding:'utf8',windowsHide:true}).trim().split(/\r?\n/)
  assert.equal(expected.length,actual.length)
  for(let i=0;i<expected.length;i++) {
    assert.equal(actual[i].kind,'static',source[i])
    assert.equal(Buffer.from(actual[i].value).toString('hex'),expected[i],source[i])
  }
})

test('closures, computed indices, dynamic tables and non-UTF-8 bytes never become partial constants',()=>{
  const expressions=[
    'enabled and "bg-card" or "bg-field"', '("w-" .. (wide and "120" or "96"))',
    '("bg-" .. select(1, ...))', '(function(x) return function() return "bg-"..x end end)("card")()',
    'setmetatable({}, {__index=function() return "bg-card" end})[index]',
    '({["x"..key]="bg-card"})[name]', 'table.concat({"w-12",suffix}," ")',
    '{"bg-card",(function(x) if not x then return x end return "w-24" end)(flag)}',
    '({"w-22","h-12"})[random(2)]','"bg-" .. --[=[ "C.Classes" ]=] tostring(data[1])',
    '"\\\\path\\255"', 'string.format([=[w-%d]=], n)', 'Utilities:resolve(id or default())',
  ]
  for(const expr of expressions) {
    for(const source of ['C.Classes(button,'+expr+')','return {classes='+expr+'}']) {
      const rows=scanSource(source)
      assert.deepEqual(rows.map(r=>r.kind),['dynamic'],source)
      assert.ok(!('value' in rows[0]))
    }
    const source=Buffer.from('local _,ns=...; ns.Materials={Button={surface='+expr+'}}')
    const files=new Map([['Materials.lua',source]])
    for(const mode of ['dynamic','auto','static']){
      const result=compileMaterials('examples/StudioKit','StudioKit',files,mode,{})
      assert.equal(result.compiled,false)
      assert.match(result.reason,/dynamic/)
      assert.equal(files.get('Materials.lua'),source)
    }
  }
  assert.equal(scanMaterials('local _,ns=...;ns.Materials={Button={surface=1e999}}'),undefined)
  assert.equal(scanMaterials('local _,ns=...;ns.Materials='+'{'.repeat(9000)+'1'+'}'.repeat(9000)),undefined)
  const malformed=Buffer.from('local _,ns=...; ns.Materials={Button={surface="X"}}')
  malformed[malformed.indexOf('X')]=255
  const files=new Map([['Materials.lua',malformed]])
  assert.equal(compileMaterials('examples/StudioKit','StudioKit',files,'static',{}).compiled,false)
  assert.equal(files.get('Materials.lua'),malformed)
})

// Independent encoder. Produce raw and run packets in file order and calculate
// expected screen-space pixels before invoking the decoder under test.
function image(next,index) {
  const w=2**next(6),h=2**next(6),stride=3+(index&1),rle=(index&2)!==0
  const expected=Buffer.alloc(w*h*4)
  const head=Buffer.alloc(18)
  const right=(index&4)!==0,top=(index&8)!==0
  head[0]=next(16);head[2]=rle?10:2;head[16]=stride*8
  head[17]=(right?16:0)|(top?32:0)|(stride===4?8:0)
  head.writeUInt16LE(w,12);head.writeUInt16LE(h,14)
  const file=[head,Buffer.alloc(head[0],0x55)]
  let pixel
  for(let i=0;i<w*h;) {
    const run=rle&&next(2),n=rle?1+next(Math.min(w*h-i,128)):1
    if(rle) file.push(Buffer.from([(run?128:0)+n-1]))
    for(let j=0;j<n;j++,i++){
      if(!run||!j){
        pixel=Buffer.from([next(256),next(256),next(256),stride===4?next(256):255])
        file.push(pixel.subarray(0,stride))
      }
      const col=i%w,row=Math.floor(i/w)
      pixel.copy(expected,4*((top?row:h-row-1)*w+(right?w-col-1:col)))
    }
  }
  return {bytes:Buffer.concat(file),expected,w,h}
}

test('seed 5120cafe | 512 raw/RLE TGA from four origins and 2048 malformed variants',()=>{
  const next=generator(seed)
  for(let i=0;i<512;i++) {
    const {bytes,expected,w,h}=image(next,i)
    const key='texture-'+i
    const before=Buffer.from(bytes)
    const decoded=decodeTga(bytes,key)
    assert.deepEqual(decoded.data,expected,key)
    assert.deepEqual(decodeTga(encodeTga(w,h,decoded.data),key).data,expected)
    assert.deepEqual(bytes,before)
    const wrongSize=Buffer.from(bytes);wrongSize.writeUInt16LE([0,3,8192,65535][i%4],12)
    const wrongBits=Buffer.from(bytes);wrongBits[17]|=i%2?64:3
    const packet=Buffer.from(bytes);packet[2]=10;packet[18+packet[0]]=255
    packet.writeUInt16LE(1,12);packet.writeUInt16LE(1,14)
    for (const bad of [wrongSize,wrongBits,packet,bytes.subarray(0,next(bytes.length))])
      assert.throws(()=>decodeTga(bad,key),new RegExp('Materials: '+key))
  }
})

test('a failed UV or TGA check leaves every input and the previous output untouched in all modes',t=>{
  const dir=temp(t),src=join(dir,'Palette'),zip=join(dir,'latest.zip')
  mkdirSync(src)
  const original=encodeTga(4,4,Buffer.alloc(64,128))
  const valid='local _,ns=...;ns.Materials={Button={surface={file="Interface/AddOns/Palette/Ink.tga",uv={0,1,0,1}}}}'
  const inputs={'Palette.toc':'## Interface: 120107\nMaterials.lua\n','lycheeui.json':'{"materials":{"source":"Materials.lua"}}','Materials.lua':valid,'Ink.tga':original}
  for (const [path,data] of Object.entries(inputs)) writeFileSync(join(src,path),data)
  buildAddon(src,{mode:'static',strict:true,out:zip})
  const good=readFileSync(zip)
  for(const [data,image,pattern] of [
    [valid.replace('0,1,0,1','0,0,0,.5'),original,/UV/],
    [valid.replace('0,1,0,1','0,1,.5,1.25'),original,/UV/],
    [valid,original.subarray(0,-1),/truncated/],
  ]) {
    inputs['Materials.lua']=data;inputs['Ink.tga']=image
    writeFileSync(join(src,'Materials.lua'),data);writeFileSync(join(src,'Ink.tga'),image)
    for (const mode of ['dynamic','auto','static']) {
      assert.throws(()=>buildAddon(src,{mode,strict:true,out:zip}),pattern)
      assert.deepEqual(readFileSync(zip),good)
      for(const [file,content] of Object.entries(inputs)) assert.deepEqual(readFileSync(join(src,file)),Buffer.from(content))
    }
  }
})

test('small stress fixture checks byte-stable builds, real style hits and runtime fallback',()=>{
  const output=execFileSync(process.execPath,['docs/experiments/compiler-stress.mjs','--small'],{encoding:'utf8',windowsHide:true})
  const v=JSON.parse(output)
  assert.equal(v.samples.length,8)
  assert.equal(v.sourceUnchanged,true)
  assert.equal(v.reproducible,true)
  assert.deepEqual(v.sha256.auto,v.sha256.static)
})

test('scanner bounds recursion before malformed or very deeply nested input reaches the VM',()=>{
  const deep='return {classes='+'('.repeat(15000)+'"w-12"'+')'.repeat(15000)+'}'
  const result=scanSource(deep)
  assert.equal(result.length,1)
  assert.equal(result[0].kind,'dynamic')
  assert.match(result[0].message,/nesting/)
})
