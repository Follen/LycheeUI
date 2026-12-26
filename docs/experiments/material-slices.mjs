import {stage,session,wait} from '../../tools/emulator.mjs'
import {mkdirSync,readFileSync,writeFileSync} from 'node:fs'
import assert from 'node:assert/strict'
import {spawnSync} from 'node:child_process'
const rows=[]
const {loadVersion}=JSON.parse(readFileSync('.lock'))
const dir='dist/visuals/emulator-'+loadVersion+'/probes/material-slice-'
stage('examples/LycheeGallery',addon=>{
 for(const scale of [1,.8])session(addon,{viewport:'760x300',scale},s=>{
  s.lua(`LycheeGallery.screen:Hide()
   local L=LycheeUI2
   local windows={}
   for i=1,2 do
    local ctx=L:CreateContext({addon="LycheeGallery",clientAPI=i==1 and {} or nil,liveMaterials=true})
    local root=CreateFrame("Frame",nil,UIParent);root:SetAllPoints(UIParent)
    local bg=root:CreateTexture(nil,"BACKGROUND");bg:SetAllPoints();bg:SetColorTexture(.05,.056,.067,1)
    local area=CreateFrame("Frame",nil,root)
    area:SetPoint("CENTER");area:SetSize(308,90)
    local p=ctx.C.Panel(area,"primary",10)
    ctx:SetMaterial(p,"surface",{file=ctx:GetToken("media").."mask-10.tga",slice={128,128,14,15,17,20}})
    windows[i]={root,area,p}
   end
   function SliceCase(index,width,height)
    if width then for i,w in ipairs(windows) do w[1]:SetShown(i==index);if i==index then w[2]:SetSize(width,height) end end end
    return #windows[index][3]._skinNine
   end`)
  for(const [width,height] of [[308,90],[118,154],[18,14],[220,80]]){
   const frames=[]
   for(let i=1;i<=2;i++){
    s.lua('SliceCase('+i+','+width+','+height+')')
    s.actions(wait(4))
    const parts=Number(s.lua('return SliceCase('+i+')'))
    assert.equal(parts,i===1||width===18?9:1)
    const path=dir+scale+'-'+width+'-'+i+'.png'
    const hash=s.capture(path)
    frames.push({parts,path,hash})
   }
   const metric=op=>{
    const result=spawnSync(process.env.MAGICK||'magick',['compare','-metric',op,frames[0].path,frames[1].path,'null:'],{encoding:'utf8',windowsHide:true})
    assert.ok(result.status<=1,result.stderr)
    return result.stderr.trim()
   }
   const changed=frames[0].hash===frames[1].hash?0:parseInt(metric('AE'),10)
   const delta=changed?Math.round(Number(metric('PAE').match(/\(([^)]+)\)/)[1])*255):0
   console.log(scale,width,changed,delta)
   rows.push({scale,width,height,frames,changed,delta})
  }
  s.status()
 })
})
mkdirSync('docs/experiments/'+loadVersion,{recursive:true})
writeFileSync('docs/experiments/'+loadVersion+'/material-slices.json',JSON.stringify(rows,null,2)+'\n')
