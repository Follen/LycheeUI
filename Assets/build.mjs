// Offline asset compiler. Run with Node and ImageMagick 7 from any directory.
import {execFileSync} from "node:child_process"
import {readFileSync,writeFileSync,existsSync} from "node:fs"
import {fileURLToPath} from "node:url"
import {rows} from "./glyphs.mjs"
import {glow} from "./glow.mjs"
import {pictogram} from "./pictograms.mjs"
process.chdir(fileURLToPath(new URL("..",import.meta.url)))
const check=process.argv.includes("--check")
function output(name,data) {
  if(check) {
    if(!readFileSync(name).equals(Buffer.from(data))) throw Error("asset is stale: "+name)
  } else writeFileSync(name,data)
}
function tga(name,w,h,pixels){
  if(pixels.length!==w*h*4) throw Error(name)
  const data=Buffer.alloc(18+pixels.length)
  data[2]=2
  data.writeUInt16LE(w,12);data.writeUInt16LE(h,14)
  data[16]=32;data[17]=8
  for(let y=0;y<h;y++)for(let x=0;x<w;x++){
    const p=(y*w+x)*4,i=18+((h-1-y)*w+x)*4
    data[i]=pixels[p+2];data[i+1]=pixels[p+1];data[i+2]=pixels[p]
    data[i+3]=pixels[p+3]
  }
  output("Media/"+name+".tga",data)
}
function mask(name,w,h,distance){
  const pixels=Buffer.alloc(w*h*4,255)
  for(let y=0;y<h;y++)for(let x=0;x<w;x++){
    pixels[(y*w+x)*4+3]=Math.round(Math.min(1,Math.max(0,.5-distance(x+.5,y+.5)))*255)
  }
  tga(name,w,h,pixels)
}
// Hue increases counterclockwise from red. Two transparent texels protect the rim.
{
  const disk=Buffer.alloc(256*256*4)
  for(let y=0;y<256;y++)for(let x=0;x<256;x++){
    const u=x-127.5,v=127.5-y,r=Math.hypot(u,v)
    const h=(Math.atan2(v,u)*3/Math.PI+6)%6,s=Math.min(1,r/126)
    const i=(y*256+x)*4
    for(let c=0;c<3;c++){
      const k=(h+6-2*c)%6
      const saturated=Math.max(0,Math.min(1,2-Math.min(k,6-k)))
      disk[i+c]=Math.round(255*(1-s+s*saturated))
    }
    disk[i+3]=Math.round(255*Math.min(1,Math.max(0,126.5-r)))
  }
  tga("color-wheel",256,256,disk)
  const ramps=Buffer.alloc(256*64*4)
  for(let y=0;y<64;y++)for(let x=0;x<256;x++){
    const i=(y*256+x)*4
    let tone=255,a=255
    if(y<16)tone=x
    else if(y<32)a=x
    else if(x<224)tone=((x>>3)^(y>>3))&1?170:105
    else {
      const d=Math.hypot(x-239.5,y-47.5)
      tone=Math.round(255*Math.max(0,Math.min(1,2.5-Math.abs(d-10))))
      a=Math.round(255*Math.min(1,Math.max(0,4.5-Math.abs(d-10)))*(.68+.32*tone/255))
    }
    ramps[i]=ramps[i+1]=ramps[i+2]=tone
    ramps[i+3]=a
  }
  tga("color-controls",256,64,ramps)
}
for(const percent of [10,33,50]){
  const r=128*percent/100
  mask("mask-"+percent,128,128,(x,y)=>Math.hypot(Math.max(0,Math.abs(x-64)-64+r),Math.max(0,Math.abs(y-64)-64+r))-r)
}
const ratios=[1,1.5,2,3,4,6,9,14]
mask("surfaces",512,256,(x,y)=>{
  const ratio=ratios[Math.floor(x/256)+2*Math.floor(y/64)]
  const dx=Math.abs(x%256-128)*ratio*28/252,dy=Math.abs(y%32-16)
  const edge=Math.hypot(Math.max(0,dx-14*ratio+5),Math.max(0,dy-9))
  const coverage=Math.min(1,Math.max(0,5.5-edge))
  return .5-coverage*(y%64<32?1:.62-.009*(y%32))
})
mask("capsules",512,512,(x,y)=>{
  const cell=Math.floor(x/256)+Math.floor(y/32)*2
  const ratio=2**(cell/8)
  const dx=Math.abs(x%256-128)*ratio*28/252
  return Math.hypot(Math.max(0,dx-14*(ratio-1)),Math.abs(y%32-16))-14
})
const endHeights=[32,30,40,36,44,42,45,48,56,54,64,60,63,66,69,72]
mask("rounded-ends",128,256,(x,y)=>{
  const cell=Math.floor(x/32)+Math.floor(y/64)*4
  const radius=60*12/endHeights[cell]
  const dx=Math.max(0,1-(x%32-2)/28)*radius
  const dy=Math.max(0,Math.abs(y%64-32)-30+radius)
  return Math.hypot(dx,dy)-radius
})
mask("rails",512,256,(x,y)=>{
  const ratio=2**(Math.floor(y/16)*.4)
  const dx=Math.abs(x-256)*ratio*14/508
  const dy=Math.abs(y%16-8)
  return Math.hypot(Math.max(0,dx-7*(ratio-1)),dy)-7
})
mask("indicator",16,128,(x,y)=>Math.hypot(x-8,Math.max(0,Math.abs(y-64)-56))-8)
// A hollow border shares four tinted corners. Two gutter pixels separate
// neighbouring cells. The last two pixels continue the horizontal/vertical edge.
mask("borders",512,256,(x,y)=>{
  const step=1+Math.floor(x/64)+Math.floor(y/64)*8
  const distance=Math.hypot(Math.max(0,62-x%64),Math.max(0,62-y%64))
  return Math.max(distance-60,step===32?-1:60*(1-step/32)-distance)
})
// A 120px quadrant can draw a 240px dial. 25 partial arcs + track and cap.
mask("arcs",1024,512,(x,y)=>{
  const i=Math.floor(x/128)+Math.floor(y/128)*8
  x=x%128-4;y=y%128-4
  if(i===25)return Math.abs(Math.hypot(x-60,y-60)-53)-6
  if(i===26)return Math.hypot(x-60,y-60)-59
  if(i>24)return 1
  const a=(i+1)*Math.PI/50
  const dx=Math.max(0,x),dy=Math.max(0,120-y)
  const dist=Math.abs(Math.hypot(dx,dy)-106)-12
  return i===24?dist:Math.max(dist,dx*Math.cos(a)-dy*Math.sin(a))
})
glow(tga)
if(process.argv.includes("--shapes")) {
 console.log("Checked procedural masks, surfaces, borders, arcs and glow textures")
 process.exit(0)
}
const convert=(args,input)=>execFileSync(process.env.MAGICK||"magick",args,{input,maxBuffer:16*1024*1024,windowsHide:true})
const glyphs=Object.assign({},...rows)
if(rows.some(r=>Object.keys(r).length!==16)||Object.keys(glyphs).length!==128)throw Error("glyph directory")
const paths=Object.values(glyphs).map((v,i)=>{
  const x=i%16*64+8,y=Math.floor(i/16)*64+8
  return '<path transform="translate('+x+' '+y+') scale(2)" fill="'+(v.fill?'white':'none')+'" d="'+(v.d||v)+'"/>'
})
const svg='<svg xmlns="http://www.w3.org/2000/svg" width="3072" height="1536" viewBox="0 0 1024 512" stroke="white" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round">'+paths.join("")+'</svg>'
const icons=convert(["-background","none","rsvg:-","-resize","1024x512!","-depth","8","rgba:-"],svg)
for(let i=0;i<icons.length;i+=4)icons.fill(255,i,i+3)
tga("symbols",1024,512,icons)
const art=Object.entries(glyphs).map(([key,v],i)=>{
  const x=i%16*64+4,y=Math.floor(i/16)*64+4
  return '<g transform="translate('+x+' '+y+') scale(2.333333)">'+pictogram(key,v)+'</g>'
})
const layer=svg.slice(0,svg.indexOf('<path')).replace('stroke="white"','stroke="none"')+art.join("")+'</svg>'
const painted=convert(["-background","none","rsvg:-","-resize","1024x512!","-depth","8","rgba:-"],layer)
for(const [i,key] of Object.keys(glyphs).entries()){
  const asset="Assets/Sources/Icons/"+key+".tga"
  if(!existsSync(asset))continue
  const rgba=convert([asset,"-resize","64x64!","-depth","8","rgba:-"])
  for(let y=0;y<64;y++)rgba.copy(painted,((Math.floor(i/16)*64+y)*1024+i%16*64)*4,y*256,(y+1)*256)
}
tga("pictograms",1024,512,painted)
const base=Object.keys(glyphs)
const names=base.concat(base.map(key=>"mono-"+key))
if(new Set(names).size!==names.length)throw Error("duplicate atlas key")
output("Runtime/Generated/AtlasData.lua",["-- Generated by Assets/build.mjs. Do not hand-edit.","local _,ns=...","local L=ns.LycheeUILoad","if not L then return end",
 "L.PanelEndCells={"+endHeights.map((h,i)=>"["+h+"/12]="+i).join(",")+"}",
 "L.SpriteColumns,L.SpriteRows="+base.length/rows.length+","+rows.length,"ns.LycheeSprites={",
 ...base.map((name,i)=>' ["'+name+'"]='+(i+1)+','),"}",""].join("\n"))
console.log(check?"Verified":"Built",names.length,"named sprites, arc atlas, 32 border widths and 3 masks")
