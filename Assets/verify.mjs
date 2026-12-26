// Independent check of the files shipped to WoW. No image tools required.
import {readFileSync,existsSync} from "node:fs"
import {fileURLToPath} from "node:url"
import assert from "node:assert/strict"
process.chdir(fileURLToPath(new URL("..",import.meta.url)))
function read(name,w,h){
 const raw=readFileSync(name)
 assert.equal(raw[0],0);assert.equal(raw[2],2)
 assert.equal(raw.readUInt16LE(12),w);assert.equal(raw.readUInt16LE(14),h)
 assert.equal(raw[16],32);assert.equal(raw[17],8)
 const footer=raw.subarray(-18,-1).toString("ascii")==="TRUEVISION-XFILE."?26:0
 assert.equal(raw.length,18+w*h*4+footer)
 return (x,y)=>raw.subarray(18+((h-1-y)*w+x)*4,18+((h-1-y)*w+x+1)*4)
}
const ids=Object.fromEntries([...readFileSync("Runtime/Generated/AtlasData.lua","utf8").matchAll(/\["([^"]+)"\]=(\d+)/g)].map(m=>[m[1],+m[2]]))
assert.equal(Object.keys(ids).length,128)
for (const [name,id] of Object.entries(ids)) {
 assert(id>=1&&id<=128&&!name.startsWith('mono-'))
 ids["mono-"+name]=id+128
}
assert.equal(Object.keys(ids).length,256)
assert.equal(new Set(Object.values(ids)).size,256)
for(const [name,id] of Object.entries(ids)){
 assert(id>=1&&id<=256)
 if(id<=128)assert.equal(ids["mono-"+name],id+128)
}
for(const file of ["scenes","relics"])assert(!existsSync("Media/"+file+".tga"),"stale illustration sheet in shared media")
for(const name of ["pictograms","symbols"]){
 const at=read("Media/"+name+".tga",1024,512)
 for(let i=0;i<128;i++){
  let count=0
  for(let y=0;y<64;y++)for(let x=0;x<64;x++){
   const pixel=at(i%16*64+x,Math.floor(i/16)*64+y)
   if(pixel[3]>40)count++
   if(name==="symbols")assert(pixel[0]===255 && pixel[1]===255 && pixel[2]===255)
  }
  assert(count>64 && count<4000,"blank or opaque tile "+name+" "+i)
 }
 if(name==="pictograms")for(const role of ["role-tank","role-healer","role-dps"]){
  const source=read("Assets/Sources/Forever/"+role+".tga",64,64)
  const id=ids[role]-1
  for(let y=0;y<64;y++)for(let x=0;x<64;x++)
   assert(at(id%16*64+x,Math.floor(id/16)*64+y).equals(source(x,y)),role+" pixel "+x+","+y)
 }
}
for(const radius of [10,33,50]){
 const at=read("Media/mask-"+radius+".tga",128,128)
 assert.equal(at(0,0)[3],0)
 assert.equal(at(64,64)[3],255)
}
const disk=read("Media/color-wheel.tga",256,256)
assert.equal(disk(0,0)[3],0)
assert(disk(127,128).subarray(0,3).every(v=>v>=253))
for(let i=0;i<6;i++){
 const a=i*Math.PI/3
 const [b,g,r,alpha]=disk(Math.round(127.5+124*Math.cos(a)),Math.round(127.5-124*Math.sin(a)))
 assert.equal(alpha,255)
 assert.deepEqual([r,g,b].map(v=>v>245?1:v<10?0:null),[[1,0,0],[1,1,0],[0,1,0],[0,1,1],[0,0,1],[1,0,1]][i])
}
const ramps=read("Media/color-controls.tga",256,64)
for(let x=0;x<256;x++){
 assert.deepEqual([...ramps(x,8)],[x,x,x,255])
 assert.deepEqual([...ramps(x,24)],[255,255,255,x])
}
assert.equal(ramps(240,48)[3],0);assert.equal(ramps(230,48)[3],255)
const soft=read("Media/surfaces.tga",512,256)
for(let i=0;i<8;i++){
 const x=(i%2)*256,y=Math.floor(i/2)*64
 assert.equal(soft(x+128,y+16)[3],255)
 assert(soft(x+128,y+44)[3]>soft(x+128,y+52)[3])
 for(const dy of [0,32])assert.equal(soft(x+2,y+2+dy)[3],0)
}
const capsules=read("Media/capsules.tga",512,512)
for(let i=0;i<32;i++){
 const x=(i%2)*256,y=Math.floor(i/2)*32
 assert.equal(capsules(x+2,y+2)[3],0)
 assert.equal(capsules(x+128,y+16)[3],255)
 assert.equal(capsules(x+128,y)[3],0)
 assert(capsules(x+2,y+15)[3]>100)
 for(let dx=0;dx<128;dx++)assert.equal(capsules(x+dx,y+11)[3],capsules(x+255-dx,y+20)[3])
}
const ends=read("Media/rounded-ends.tga",128,256)
for(let i=0;i<16;i++){
 const x=i%4*32,y=Math.floor(i/4)*64
 assert.equal(ends(x+2,y+2)[3],0)
 assert.equal(ends(x+29,y+32)[3],255)
 assert.equal(ends(x+29,y)[3],0)
 for(let dx=0;dx<32;dx++)for(let dy=0;dy<32;dy++){
  const a=ends(x+dx,y+dy)[3]
  assert.equal(a,ends(x+dx,y+63-dy)[3])
  if(dx>0)assert(a>=ends(x+dx-1,y+dy)[3])
 }
}
const rail=read("Media/rails.tga",512,256)
for(let i=0;i<16;i++){
 const y=i*16
 assert.equal(rail(2,y+1)[3],0)
 assert.equal(rail(256,y+8)[3],255)
 assert.equal(rail(256,y)[3],0)
 assert(rail(2,y+7)[3]>100)
}
const mark=read("Media/indicator.tga",16,128)
assert.equal(mark(0,0)[3],0);assert.equal(mark(0,64)[3],255);assert.equal(mark(8,64)[3],255)
const arcs=read("Media/arcs.tga",1024,512)
let last=0
for(let i=0;i<25;i++){
 let ink=0
 for(let y=4;y<124;y++)for(let x=4;x<124;x++)ink+=arcs(i%8*128+x,Math.floor(i/8)*128+y)[3]
 assert(ink>last,"non-increasing arc at "+i)
 last=ink
}
const stroke=read("Media/borders.tga",512,256)
for(let i=0;i<32;i++){
 const x=i%8*64,y=Math.floor(i/8)*64
 assert.equal(stroke(x,y)[3],0)
 assert.equal(stroke(x+2,y+62)[3],255)
 assert.equal(stroke(x+61,y+61)[3],i===31?255:0)
 const width=Array.from({length:60},(_,n)=>stroke(x+2+n,y+61)[3]/255).reduce((a,b)=>a+b)
 assert(Math.abs(width-60*(i+1)/32)<.1)
}
const edge=read("Media/glow.tga",1024,512)
for(let i=0;i<16;i++){
 const cx=i%8*128+64,cy=Math.floor(i/8)*128+64
 if(i<14||i===15)assert.equal(edge(cx,cy)[3],0)
 if(i<13)assert(edge(cx+48,cy)[3]>235)
 if(i===14)assert.equal(edge(cx,cy)[3],255)
 assert(edge(cx-64,cy-64)[3]<5)
}
for(const [name,w,h] of [["loop",512,256],["ant",256,256],["pixel",256,256]]){
 const at=read("Media/glow-"+name+".tga",w,h)
 const frames=new Set()
 for(let y=0;y<h;y+=64)for(let x=0;x<w;x+=64){
  assert.equal(at(x+32,y+32)[3],0)
  let ink=0,key=0
  for(let j=0;j<64;j++)for(let i=0;i<64;i++){
   const p=at(x+i,y+j)
   assert(p[0]===255&&p[1]===255&&p[2]===255)
   if(i===0||i===63||j===0||j===63)assert(p[3]<8)
   ink+=p[3]
   key=(Math.imul(key,31)+p[3])|0
  }
  assert(ink>36000&&ink<(name==='loop'?180000:105000),name+" frame "+x+","+y+" ink "+ink)
  frames.add(key)
 }
 assert.equal(frames.size,w*h/4096)
}
console.log("Verified 256 sprites, 12,288 role pixels, 25 arcs, 32 borders, soft fills and 64 distinct glow frames")
