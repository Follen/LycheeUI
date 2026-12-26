import { isUtf8 } from 'node:buffer'
import { existsSync, readFileSync } from 'node:fs'
import { join } from 'node:path'
import { createHash } from 'node:crypto'
import { scanMaterials } from './scan.mjs'
import { catalog, quote, field } from './compile.mjs'

const spriteSheet = 'Generated/Materials.tga'
const sizes = { arc:[1024,512], shadow:[128,128], border:[512,256], glow:[1024,512], orbit:[512,256],
  ant:[256,256], pixel:[256,256], rail:[512,256], wheel:[256,256], controls:[256,64] }
const pow2 = n => n > 0 && (n & (n - 1)) === 0
const nextPower = n => 2 ** Math.ceil(Math.log2(n))
const clamp = (x,n) => Math.min(n - 1, Math.max(0, x))
const fail = message => { throw Error('Materials: ' + message) }
const object = x => x && typeof x === 'object' && !Array.isArray(x)
const clean = s => s.replaceAll('\\','/')
const unit = n => Number.isFinite(n) && n >= 0 && n <= 1
const positive = n => Number.isInteger(n) && n > 0
// Only nil and false are falsy in Lua. In particular 0 and "" need validation.
const present = value => value != null && value !== false

// Normalize to BGRA rows, top first. Decode only declared local sources.
export function decodeTga(bytes, name) {
  const bad = message => fail(name + ' ' + message)
  if (bytes.length < 18 || bytes[1] !== 0 || ![2,10].includes(bytes[2]) || ![24,32].includes(bytes[16]) || bytes[17] & 192) bad('expected a 24/32-bit truecolor TGA (raw or RLE)')
  const w = bytes.readUInt16LE(12), h = bytes.readUInt16LE(14), stride = bytes[16] / 8
  if (!pow2(w) || !pow2(h) || w > 4096 || h > 4096) bad('expected power-of-two dimensions up to 4096')
  if ((bytes[17] & 15) !== 0 && !(stride === 4 && (bytes[17] & 15) === 8)) bad('invalid alpha depth')
  const data = w <= 256 && h <= 256 ? Buffer.alloc(w*h*4) : undefined
  let cursor = 18 + bytes[0], i = 0
  const pixels = w*h
  while (i < pixels) {
    let count = pixels, repeat = false
    if (bytes[2] === 10) {
      if (cursor >= bytes.length) bad('truncated RLE header')
      const code = bytes[cursor++]
      repeat = !!(code & 128)
      count = (code & 127) + 1
    }
    const next = cursor + (repeat ? 1 : count) * stride
    if (next > bytes.length || i + count > pixels) bad('truncated or overflowing image data')
    if (data) for (let n = 0; n < count; n++) {
      const index = i+n, x = index%w, y = Math.floor(index/w)
      const dst = ((bytes[17]&32 ? y : h-1-y)*w + (bytes[17]&16 ? w-1-x : x))*4
      const src = cursor + (repeat ? 0 : n*stride)
      data[dst] = bytes[src]; data[dst+1] = bytes[src+1]; data[dst+2] = bytes[src+2]
      data[dst+3] = stride === 4 ? bytes[src+3] : 255
    }
    i += count
    cursor = next
  }
  return { w,h,data, ambiguousAlpha:stride===4 && (bytes[17]&15)===0 }
}

export function encodeTga(w,h,pixels) {
  if (pixels.length !== w*h*4) fail('wrong BGRA byte count')
  const out = Buffer.alloc(18 + w*h*4)
  out[2] = 2
  out.writeUInt16LE(w,12);out.writeUInt16LE(h,14)
  out[16] = 32;out[17] = 8
  for (let y=0;y<h;y++) pixels.copy(out,18+(h-1-y)*w*4,y*w*4,(y+1)*w*4)
  return out
}

function pack(images) {
  const ranked = [...images].sort((a,b)=>b.h-a.h || b.w-a.w || a.index-b.index)
  let best
  const pad = 2
  for (let width=nextPower(ranked.reduce((w,i)=>Math.max(w,i.w),0)+pad*2);width<=1024;width*=2) {
    const placed=[]
    let x=0,y=0,row=0
    for (const image of ranked) {
      if (x+image.w+pad*2>width) { y+=row;x=row=0 }
      placed.push({image,x:x+pad,y:y+pad})
      row=Math.max(row,image.h+pad*2)
      x+=image.w+pad*2
    }
    const height=nextPower(y+row)
    if (height>1024) continue
    if (!best || width*height<best.area || width*height===best.area && Math.abs(width-height)<best.aspect)
      best={placed,width,height,area:width*height,aspect:Math.abs(width-height)}
  }
  if (!best) return
  const {width,height,placed}=best
  const data=Buffer.alloc(width*height*4)
  for (const {image,x,y} of placed) {
    const {w,h}=image
    for (let j=-pad;j<h+pad;j++) for (let i=-pad;i<w+pad;i++) {
      const src=(clamp(j,h)*w+clamp(i,w))*4
      data.writeUInt32LE(image.data.readUInt32LE(src),((y+j)*width+x+i)*4)
    }
    image.uv=[x/width,(x+w)/width,y/height,(y+h)/height]
  }
  return {width,height,bytes:encodeTga(width,height,data)}
}

function phase(name) {
  let flags=0, pointer=0
  if (name==='rest') return 0
  for (const word of name.split(':')) {
    if (word==='selected'||word==='checked') flags|=4
    else if (word==='focus'||word==='expanded') flags|=8
    else if (!pointer && ['hover','pressed','disabled'].includes(word)) pointer=['','hover','pressed','disabled'].indexOf(word)
    else fail('invalid state '+name)
  }
  return flags+pointer
}

function plan(states) {
  const routes=Object.create(null)
  for (const slot of new Set(Object.values(states).flatMap(Object.keys))) {
    const v=[]
    for (let i=1;i<16;i++) {
      const p=i%4, flags=i-p, selected=flags%8, focus=flags-selected
      const m=[i,selected+p,focus+p,p,flags,selected,focus].find(code=>states[code]?.[slot])
      v.push(m ?? 0)
    }
    routes[slot]=String.fromCharCode(...v)
  }
  return routes
}

// Intern complete descriptions (including tint, UV and format), and keep
// asset aliases separate so replacing one never changes its sibling.
function emit(root,descriptors,stateTables) {
  const pool=new Map(), rows=['local _,ns=...','local a={}']
  function value(v) {
    if (typeof v==='string') return quote(v)
    if (typeof v!=='object') return String(v)
    if (Array.isArray(v)) return '{'+v.map(value).join(',')+'}'
    // Numeric state codes are the only generated numeric keys. Asset names
    // are strings even if they look like numbers, "states", "file" or "end".
    const codes=stateTables.has(v)
    const fields=Object.keys(v).sort().map(k=>(codes?'['+k+']':field(k))+'='+value(v[k]))
    const text='{'+fields.join(',')+'}'
    if (!descriptors.has(v)) return text
    if (!pool.has(text)) {
      const ref='a['+(pool.size+1)+']'
      pool.set(text,ref);rows.push(ref+'='+text)
    }
    return pool.get(text)
  }
  rows.push('ns.Materials='+value(root))
  return { pooled:pool.size,bytes:Buffer.from(rows.join('\n')+'\n') }
}

function localPath(file,addon) {
  if (typeof file!=='string') return
  const s=clean(file), prefix='Interface/AddOns/'+addon+'/'
  if (!s.toLowerCase().startsWith(prefix.toLowerCase())) return
  const rel=s.slice(prefix.length)
  if (rel.split('/').some(x=>x==='.'||x==='..'||!x)) fail('invalid private file '+file)
  if (/^libs\/lycheeui\//i.test(rel)) return
  return rel
}

function validate(src,format,slot,meta) {
  if (!object(src) || present(src.file)===present(src.sprite)) fail('expected file or sprite in '+slot)
  if (present(src.file) && !positive(src.file) && !(typeof src.file==='string' && src.file.length)) fail('invalid file in '+slot)
  if (present(src.format) && src.format!==format) fail('wrong format in '+slot+' needs '+format)
  if (present(src.sprite)) {
    if (typeof src.sprite!=='string' || !src.sprite.length) fail('invalid sprite in '+slot)
    if (present(src.uv) || present(src.slice) || format!=='image') fail('invalid sprite crop in '+slot)
    if (Object.hasOwn(meta.sprites,src.sprite)) src.spriteId=meta.sprites[src.sprite]
  }
  const c=src.tint
  if (c==='' || c!=null && typeof c!=='boolean' && typeof c!=='string' && !(Array.isArray(c) && [3,4].includes(c.length) && c.every(unit))) fail('invalid tint in '+slot)
  if (present(src.uv)) {
    const u=src.uv
    if (format!=='image'||!Array.isArray(u)||u.length!==4||!u.every(unit)||u[0]>=u[1]||u[2]>=u[3]) fail('invalid UV in '+slot)
  }
  if (present(src.slice)) {
    const s=src.slice
    if (present(src.uv) || format!=='image' || !Array.isArray(s)||s.length!==6||!s.every(positive)||s[2]+s[3]>=s[0]||s[4]+s[5]>=s[1] ||
      !['surface','hover','selected','outline','assets'].includes(slot)) fail('invalid nine-slice in '+slot)
    src.grid=[s[2]/s[0],1-s[3]/s[0],s[4]/s[1],1-s[5]/s[1]]
  }
}

// Pruning requires a dedicated, explicitly exclusive folder. Any potentially
// dynamic access outside this data file conservatively retains the sources.
function exclusive(files,source,dir) {
  if (typeof dir!=='string' || !/^[A-Za-z0-9_-]+(?:\/[A-Za-z0-9_-]+)*$/.test(dir)) return false
  for (const [path,bytes] of files) {
    if (source===path || !/\.(lua|xml|toc)$/i.test(path)) continue
    const s=bytes.toString('utf8').toLowerCase()
    if (s.includes(dir.toLowerCase().split('/')[0]) ||
        /(?:table\s*\.\s*concat|string\s*\.\s*(?:char|join)|\.\.(?!\.)|string\.format|settexture|setimage|registeratlas|setgametexture|\.tga|loadfile|loadstring)/i.test(s.replaceAll('...',''))) return false
  }
  return true
}

export function compileMaterials(dir,addon,files,mode,config) {
  const path=join(dir,'lycheeui.json')
  if (!existsSync(path)) return
  const opts=JSON.parse(readFileSync(path,'utf8')).materials
  if (!opts) return
  if (!object(opts)||typeof opts.source!=='string') fail('set materials.source to the addon data file')
  const source=clean(opts.source)
  if (!files.has(source) || !source.endsWith('.lua')) fail('missing data source '+source)
  const src=files.get(source)
  const root=isUtf8(src) && scanMaterials(src.toString('utf8'))
  if (!root) return {source,compiled:false,reason:'dynamic Lua preserved',removed:[]}
  const meta=catalog(config)
  const schema=meta.materials
  schema.defaults=Object.assign(Object.create(null),...Object.values(schema))
  const paths=new Map([...files.keys()].map(path=>[path.toLowerCase(),path]))
  const unique=new Map(), input=new Map(), refs=new Map()
  const reserved=new Set(), candidates=new Map()
  const descriptors=new WeakSet(), stateTables=new WeakSet()
  const assets=root.assets ?? Object.create(null)
  if (!object(assets)) fail('expected named assets')
  let descriptions=0,states=0
  function normalize(v) {
    if (typeof v==='string'||typeof v==='number') return {file:v}
    return v
  }
  function inspect(src,format,slot,used) {
    validate(src,format,slot,meta)
    descriptors.add(src)
    const local=localPath(src.file,addon)
    if (!local) return
    const path=paths.get(local.toLowerCase())
    if (!path) fail('missing private file '+local)
    if (!/\.tga$/i.test(path)) { reserved.add(path);return }
    let image=input.get(path)
    if (!image) {
      image=decodeTga(files.get(path),path)
      input.set(path,image)
    }
    const required=src.slice || sizes[format]
    if (required && (image.w!==required[0]||image.h!==required[1])) fail(path+' expected '+required[0]+'x'+required[1])
    if (format==='mask' && image.w!==image.h) fail(path+' expected square mask')
    if (image.ambiguousAlpha || format!=='image' || src.uv || src.slice || src.tile || src.pack===false || !image.data || image.w>128 || image.h>128) {
      reserved.add(path);return
    }
    if (!used || !opts.atlas) return
    if (!refs.has(path)) refs.set(path,new Set())
    refs.get(path).add(src)
    const id=image.w+'x'+image.h+'-'+createHash('sha256').update(image.data).digest('hex')
    if (!unique.has(id)) unique.set(id,{...image,index:unique.size})
    candidates.set(path,unique.get(id))
  }
  for (const [key,v] of Object.entries(assets)) {
    const a=normalize(v)
    if (!object(a) || typeof a.file==='string' && a.file.startsWith('@')) fail('expected concrete asset '+key)
    inspect(a,a.format||'image','assets',false)
    assets[key]=a
  }
  function part(name,body) {
    if (!object(body)) fail('invalid '+name+' layer')
    for (const [slot,v] of Object.entries(body)) {
      if (!Object.hasOwn(schema[name],slot)) fail('unknown slot '+name+'.'+slot)
      const format=schema[name][slot]
      if (v===false) continue
      descriptions++
      if (typeof v==='string' && v.startsWith('@')) {
        const asset=assets[v.slice(1)]
        if (!asset) fail('unknown asset '+v)
        inspect(asset,format,slot,true)
      } else {
        body[slot]=normalize(v)
        inspect(body[slot],format,slot,true)
      }
    }
  }
  for (const [name,body] of Object.entries(root)) {
    if (name==='assets') continue
    if (!Object.hasOwn(schema,name)) fail('unknown material component '+name)
    if (body===false) continue
    if (!object(body)) fail('invalid '+name+' layer')
    const table=body.states
    delete body.states
    part(name,body)
    if (table===false) body.states=false
    else if (table!==undefined) {
      if (!object(table)) fail('invalid '+name+' states')
      const coded=Object.create(null)
      stateTables.add(coded)
      for (const [state,row] of Object.entries(table)) {
        const id=phase(state)
        if (Object.hasOwn(coded,id)) fail('duplicate state '+state)
        if (row!==false) part(name,row)
        if (id===0) {
          if (row!==false) Object.assign(body,row)
        }
        else { coded[id]=row;states++ }
      }
      body.states=coded
      body._routes=plan(coded)
    }
  }
  const info={source,compiled:false,descriptions,states,sourceBytes:src.length,removed:[],localFiles:input.size,
    inputRgbaBytes:[...input.values()].reduce((n,f)=>n+f.w*f.h*4,0)}
  if (mode==='dynamic') return info
  const images=[...new Set([...candidates].filter(([path])=>!reserved.has(path)).map(([,image])=>image))]
  const sheet=images.length>1 && pack(images)
  const pixels=images.reduce((n,f)=>n+f.w*f.h,0)
  // Auto avoids a padded atlas costing over twice as many decoded pixels.
  const merge=sheet && (mode==='static'||sheet.width*sheet.height<=2*pixels)
  if (mode==='auto' && !merge && states<3 && descriptions<8) return {...info,reason:'small dynamic palette'}
  if (merge) {
    if (paths.has(spriteSheet.toLowerCase())) fail('reserved atlas path '+spriteSheet)
    files.set(spriteSheet,sheet.bytes)
    const trim=exclusive(files,source,opts.exclusiveDir)
    for (const [path,image] of candidates) {
      if (reserved.has(path)) continue
      for (const v of refs.get(path)) {
        v.file='Interface\\AddOns\\'+addon+'\\'+spriteSheet.replaceAll('/','\\')
        v.uv=image.uv
      }
      if (trim && path.toLowerCase().startsWith(opts.exclusiveDir.toLowerCase()+'/') &&
          !Object.values(assets).some(a=>localPath(a.file,addon)?.toLowerCase()===path.toLowerCase())) {
        files.delete(path)
        info.removed.push(path)
      }
    }
    info.atlas={path:spriteSheet,width:sheet.width,height:sheet.height,images:images.length,
      sourceRgbaBytes:pixels*4,atlasRgbaBytes:sheet.width*sheet.height*4}
  }
  const out=emit(root,descriptors,stateTables)
  files.set(source,out.bytes)
  return {...info,compiled:true,pooled:out.pooled,generatedBytes:out.bytes.length}
}
