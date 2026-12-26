import assert from 'node:assert/strict'
import { execFileSync } from 'node:child_process'
import { readFileSync, writeFileSync } from 'node:fs'
import { createHash } from 'node:crypto'
import { join } from 'node:path'
import { library } from './compile.mjs'

const catalog = JSON.parse(execFileSync(process.execPath, ['tools/agent.mts', 'catalog'],
  { cwd:library, encoding:'utf8', windowsHide:true, maxBuffer:8*1024*1024 }))
const folder = join(library, 'dist/visuals/emulator-'+catalog.build)
const presets = ['zhCN','enUS','small']
const read = path => readFileSync(join(folder,path))
const pages = {
  controls:'按钮与选择', forms:'输入与表单', charts:'数值与趋势', media:'图标与媒体', lists:'列表与表格',
  browse:'浏览与检索', feedback:'消息与反馈', overlays:'弹窗与浮层', settings:'设置与排序',
  layout:'布局与原生控件', timers:'倒计时', events:'事件时间轴', glow:'轮廓与发光', badges:'徽章',
}
const focus = {
  Badge:'badges', Tag:'badges', BadgeGroup:'badges-wrap', Group:'controls-focused', Button:'controls-pressed',
  Check:'controls-changed', Checkbox:'controls-changed', Draggable:'controls-drag', Selection:'controls-changed',
  Segmented:'controls-press', Navigation:'controls-changed', Choice:'forms-choice', Edit:'forms-focus',
  ValidatedInput:'forms-error', VirtualList:'lists-press', ScrollBar:'lists-rebound', TableHeader:'lists-rebound',
  DataTable:'lists-rebound', Pagination:'lists-rebound', Tree:'browse-search', VirtualGrid:'browse-search',
  CommandPalette:'browse-search', StateView:'feedback-success', Tabs:'feedback-success', Modal:'overlays-modal',
  ConfirmDialog:'overlays-confirm', Popover:'overlays-popover', NotificationQueue:'overlays-notification',
  RadialLayout:'overlays-popover', Snap:'overlays-popover', Tooltip:'overlays-tooltip', ColorWheel:'settings-wheel',
  ColorPicker:'settings-wheel', GradientPicker:'settings-wheel', IconPicker:'settings-icons', MultiSelect:'settings-multi',
  ReorderList:'settings-changed', KeyRecorder:'settings-changed', Container:'layout-resize', NativeButton:'layout-resize',
  TimerStack:'timers-pause', EventTimeline:'events-progress', Glow:'glow-phase1',
}
const manifests = Object.fromEntries(presets.map(id=>[id,JSON.parse(read(id+'/frames.json'))]))
const shots = manifests.zhCN.frames
const ids = Object.keys(shots)
const defaults = Object.keys(pages)
assert.deepEqual(ids.filter(id=>shots[id].state==='default').sort(), [...defaults].sort())
const first = {}
for (const page of defaults) for (const name of shots[page].members) first[name] ??= page
const visual = catalog.members.filter(m=>m.visual)
const components = {}
for (const {name} of visual) {
  const target = focus[name] ?? first[name]
  assert(shots[target]?.members.includes(name),name+' does not appear on '+target)
  components[name] = target
}
for (const id of presets) {
  const {spec,build,frames} = manifests[id]
  assert.deepEqual(Object.keys(frames).sort(),[...ids].sort())
  assert.equal(build[3],spec.locale)
  assert(Math.abs(Number(build[4])-spec.scale)<.001)
  for (const [key,frame] of Object.entries(frames)) {
    assert.deepEqual(frame.members,shots[key].members)
    const path = id+'/'+key+'.png'
    const img = read(path)
    assert.equal(img.readUInt32BE(16)+'x'+img.readUInt32BE(20),spec.viewport,path)
    assert.equal(createHash('sha256').update(img).digest('hex'),frame.sha256,path)
  }
}
const evidence = {
  version:catalog.version, build:catalog.build, game:manifests.zhCN.build.slice(0,3),
  presets:Object.fromEntries(presets.map(id=>[id,manifests[id].spec])),
  components, helpers:catalog.members.filter(m=>!m.visual).map(m=>m.name), pages,
  shots:Object.fromEntries(ids.map(key=>{
    const {page,description,state} = shots[key]
    return [key,{page,description,state}]
  })),
}
writeFileSync(join(folder,'coverage.json'),JSON.stringify(evidence,null,2)+'\n')
const template = readFileSync(join(library,'tools/gallery-index.html'),'utf8')
writeFileSync(join(folder,'index.html'),template.replace('/*gallery*/null',JSON.stringify(evidence).replaceAll('<','\\u003c')))
const table = defaults.map(page=>{
  const entries = Object.entries(components).filter(([,id])=>shots[id].page===page)
  const names = entries.map(([name,id])=>'`'+name+'`'+(id===page?'':' ('+shots[id].state+')')).join(' · ')
  return '| `'+page+'` '+pages[page]+' | '+entries.length+' | '+names+' |'
})
const markdown = table.join('\n')
if (process.argv.includes('--table')) console.log(markdown)
else assert(readFileSync(join(library,'docs/emulator.md'),'utf8').replaceAll('\r\n','\n').includes(markdown),'Refresh coverage in docs/emulator.md with --table')
console.log('Validated',visual.length,'entries,',defaults.length,'pages,',ids.length*presets.length,'captures')
