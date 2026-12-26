// Execute the snippets in the manual with their stated host dependencies.
// Only the historical v1 baseline uses a different runtime.
import { test } from 'node:test'
import assert from 'node:assert/strict'
import { execFileSync } from 'node:child_process'
import { blocks, readManuals } from '../tools/check-docs.mjs'

const pages=readManuals()
const samples=file=>blocks(pages.get(file),'lua')
const host=`
local S=dofile("tests/stubs.lua"); S.Install()
local ns={}; local LycheeUI=dofile("tests/load.lua")("Example",ns)
local function frame(owner)
 local f=CreateFrame("Frame",nil,owner or UIParent); f:SetSize(400,120); return f
end
local parent=frame()
local function run(...)
`
function exercise(source) {
  const input=host+source+'\nend\nrun("Example",ns)\n'
  try { execFileSync(process.env.LUA51||'lua',['-'],{input,windowsHide:true,encoding:'utf8',stdio:'pipe'}) }
  catch(error) { assert.fail(error.stderr+'\n'+input) }
}

const api=samples('API.md')
assert.equal(api.length,9,'Add a host and interaction check for each new API snippet')
const layout=`local ui=LycheeUI:CreateContext({reducedMotion=true,themeDefaults={avatarSize=28,avatarWidth=32,avatarHeight=24}})
local C=ui.C
local title=C.Text(parent,"Title","title")
local body=C.Text(parent,"Body","body")
local holder=frame(parent)
`
test('API examples 1–2 | the host can open, hide and resume its panel',()=>{
  exercise(`local MyAddon={UI={frame=frame(),hiding=false},db={reduceMotion=true}}
function MyAddon:Open() self.opened=true end
${api[0]}
${api[1]}
button:Fire("OnClick","LeftButton");assert(MyAddon.opened)
Open();assert(MyAddon.UI.frame:IsShown())
Close();assert(not MyAddon.UI.frame:IsShown())
Open();assert(MyAddon.UI.frame:IsShown())
`)
})
test('API examples 3–4 | token dimensions, shared native targets and font metrics',()=>{
  exercise('local MyRecipes,MyElements,StartupTheme={},{},{}\n'+api[2]+'\nassert(title:GetWidth()==360)')
  exercise(layout+`local label=title
local icon=parent:CreateTexture()
local texture=holder:CreateTexture()
${api[3]}
assert(icon:GetWidth()==32 and icon:GetHeight()==24)
assert(holder:GetWidth()==40 and width>0 and height>0 and optionWidth>0)`)
})
test('API examples 5–6 | row, column, flex and an existing layout target',()=>{
  exercise(layout+`local settings,autoApply,autoJoin=frame(parent),frame(parent),frame(parent)
${api[4]}
assert(title:GetWidth()>0 and settings:GetHeight()>0)`)
  exercise(layout+`local search,action=frame(parent),frame(parent)
${api[5]}
assert(target==holder and layout and action:GetWidth()>=64)`)
})
test('API example 7 | responsive conditions work before and after resizing',()=>{
  exercise(layout+`local panel=frame(parent)
local control,other=frame(panel),frame(panel)
${api[6]}
ui:FlushLayouts()
assert(control:GetWidth()==80 and other:GetWidth()==80)
panel:SetWidth(800);ui:FlushLayouts()
assert(control:GetWidth()==120 and other:GetWidth()==120)`)
})
test('API example 8 | recipe, external hover and an existing native label',()=>{
  exercise(layout+`local otherSource,nativeFrame=frame(parent),frame(parent)
local nativeLabel=C.Text(nativeFrame,"Button","body")
local function onClick() end
${api[7]}
assert(button.label._color==ctx.Theme.good)
otherSource:Fire("OnEnter");assert(button.label._color==ctx.Theme.brand)
otherSource:Fire("OnLeave");assert(button.label._color==ctx.Theme.good)
assert(nativeStyle and style and button:GetWidth()==100)`)
})
test('API example 9 | pooled element changes its business key',()=>{
  exercise(layout+`local row=frame(parent)
row.title=C.Text(row,"Title","body")
row.icon=row:CreateTexture()
local businessKey,nextBusinessKey=1,42
${api[8]}
assert(row:GetHeight()==70)`)
})
test('v2 manual | reusable party state, atlas entry and window dismissal',()=>{
  const code=samples('docs/v2.md')
  assert.equal(code.length,2)
  exercise(code.join('\n')+`
assert(ns.example.window:IsShown() and ctx:GetSpriteInfo("action-on"))
setMembers(5);setMembers(1)
close:Fire("OnClick","LeftButton")
assert(not root:IsShown() and ctx:IsHiding())`)
})
test('scenario guide | client gate, image crop, action slot and grid recycling',()=>{
  const code=samples('docs/v21.md')
  assert.equal(code.length,3)
  exercise(`local texture=parent:CreateTexture()
${code[0]}
local C=ui.C
local fileFromAddon,fileFromGame="Interface\\\\AddOns\\\\Example\\\\Art.tga",130871
local items={}
for i=1,100 do items[i]={file=fileFromGame,count=i,key="F",color="blue"} end
${code[1]}
${code[2]}
assert(grid:GetWidth()==400 and image:GetWidth()==160)
grid:SetCount(1);grid:SetCount(0)
`)
})
test('portable skill | click, hide and reopen, then resolve a host utility and a private token',()=>{
  const path='skills/lycheeui-addon/references/'
  const author=samples(path+'authoring.md')
  const compiler=samples(path+'compiler.md')
  assert.equal(author.length,2)
  assert.equal(compiler.length,1)
  exercise(author[0]+`
button:Fire("OnClick","LeftButton");assert(button.active)
host:Hide();assert(ui:IsHiding())
host:Show();assert(not ui:IsHiding())`)
  exercise(`local addon,ns=...
local L=ns.LycheeUI
${compiler[0]}
local button=ui.C.Button(parent,"Demo",96,nil,{classes="badgeButton"})
assert(button.fill.color==ui.Theme.privateTint)`)
})
