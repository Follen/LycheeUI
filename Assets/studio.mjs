// Deterministic neutral swatches for the optional third-party example only.
import { mkdirSync,writeFileSync } from "node:fs"
import { join } from "node:path"
import { fileURLToPath } from "node:url"
import { encodeTga } from "../tools/materials.mjs"
const dir=fileURLToPath(new URL("../examples/StudioKit/",import.meta.url))
function tile(folder,name,size,sample) {
 const pixels=Buffer.alloc(size*size*4)
 for(let j=0;j<size;j++) for(let i=0;i<size;i++){
  const x=(i+.5)/size,y=(j+.5)/size
  const [gray,alpha=1]=sample(x,y,i,j)
  const offset=(j*size+i)*4
  pixels.fill(Math.round(Math.max(0,Math.min(1,gray))*255),offset,offset+3)
  pixels[offset+3]=Math.round(Math.max(0,Math.min(1,alpha))*255)
 }
 mkdirSync(join(dir,folder),{recursive:true})
 writeFileSync(join(dir,folder,name+".tga"),encodeTga(size,size,pixels))
}
tile("Art","Card",64,(x,y)=>{
 const d=Math.hypot(Math.max(0,Math.abs(x-.5)*64-18),Math.max(0,Math.abs(y-.5)*64-18))
 return [1-.055*y,14.5-d]
})
const swatches={
 Satin:(x,y)=>[1-.12*y],
 Silk:(x,y)=>[.98-.15*y+.02*Math.cos(x*3.14)],
 Grain:(x,y,i,j)=>[(Math.floor((i+j)/4)%2?.86:1)-.07*y],
 Haze:(x,y)=>[.86+.14*Math.sin(x*Math.PI)],
 Rim:(x,y)=>[1-.06*y],
 Press:(x,y)=>[.82+.16*y],
 Rail:(x,y)=>[.83+.17*y],
 Frost:(x,y)=>[1-.1*y],
 Ink:(x,y)=>[.93-.1*y+.04*x],
}
for(const [name,sample] of Object.entries(swatches)) tile("Swatches",name,32,sample)
