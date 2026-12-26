const button = 'backed fontSize height hoverColor hoverTextColor lineHeight pressedColor radius selectedTextColor selectionColor selectionFill selectionMark surfaceColors textColor variant'
const action = 'classes recipe'
const badge = 'font height iconGap iconSize inset maxWidth radius tone variant'
const picker = 'empty onChange placeholder rows search value width'
const view = 'height rowHeight width'
const list = 'batchSize flowText initializeRow onGeometryChanged onRowRelease recipe recycleRows rowTextResolver timeBudgetMs'
const layout = 'align anchor direction gap height includeHidden justify lineGap manageHeight manageWidth maxHeight maxWidth minHeight minWidth onLayout padding flowWrap track width x y'
const timer = 'animate color font imminent precision showTime timers track warning'
const sweep = 'id native round'
const plot = 'capacity color gap height max min stroke values width'
const lease = 'restoreShown owner onLost'
const choices = 'button columns gap height minWidth multiple onChange value width'

const fields: Record<string, string[]> = {
  ActionSlot: ['background badge badgeColor badgePoint binding bindingPoint border cooldown count countPoint crop disabled file glow inset mask radius size'],
  Avatar: ['background color file font initials size status'],
  Badge: [badge, 'background classes color icon max point showZero width x y'],
  BadgeGroup: [badge, 'gap rowGap width'],
  Box: [layout, 'paddingTop paddingLeft paddingRight paddingBottom fit basis grow shrink participate reserve managePoints classes conditions items content layout'],
  Button: [button, action],
  Checkbox: ['boxSize radius size'],
  ChipGroup: [choices],
  ChoiceTrigger: [button],
  ColorPicker: ['alpha brightnessLabel mode onChange onInput opacityLabel round value width'],
  ColorWheel: ['onChange onInput size value'],
  Column: [layout, 'mode'],
  ColumnChart: [plot],
  CommandPalette: [view, 'items match onSelect placeholder'],
  ConfirmDialog: ['accept buttonWidth cancel height width'],
  Container: ['left right'],
  CooldownOverlay: [timer, sweep],
  DataTable: [view, 'format onPreferenceChanged onSort rows'],
  Delta: ['align baseline down flat font format height inverse up value width'],
  Disclosure: ['arrow bodyHeight build button expanded gap height onChange width'],
  Draggable: ['onStart onStop'],
  Element: ['classes key owner rowElementKey rowElementState rowSlots rowTemplate scope slots stateOwner template variant'],
  EmptyState: ['height icon width'],
  EventTimeline: [timer, 'capacity gap height itemSize lanes vertical width window reverse'],
  FormRow: ['detail gap height width'],
  Glow: ['blend color duration intensity key level offset once overlay preset radius shape side size speed static width'],
  GradientPicker: ['alpha axis brightnessLabel first from last mode onChange onInput opacityLabel round swap to width'],
  Heatmap: ['cold columns gap height hot rows width'],
  IconButton: [button, action, 'iconSize'],
  IconPicker: [picker],
  IconSlot: ['badge badgeColor badgePoint cooldown count countPoint glow size style'],
  IconStrip: ['badgeColor badgePoint countPoint direction gap items overflow overflowBackground overflowColor overflowFormat size styles'],
  IconToggle: [button, action, 'size value iconSize'],
  Image: ['crop file fit focusX focusY height mask round sourceHeight sourceWidth sprite tint width'],
  KeyRecorder: ['onChange placeholder prompt value width'],
  List: [list],
  LogView: [view, 'capacity color font'],
  Meter: ['absorb absorbColor absorbMode color forecast gain height loss marker reverse thickness threshold ticks total track value vertical width'],
  MultiSelect: [picker],
  NativeButton: [lease, 'minWidth text'],
  NativeFrame: [lease],
  NativeInput: [lease, 'container contentInset hide padding scripts textInsets'],
  Navigation: [button, action],
  NotificationQueue: ['capacity duration pauseOnHover width'],
  NumberStepper: ['buttonWidth format max min onChange step value width'],
  Pagination: ['height onChange pages value width'],
  Popover: ['align dismissOutside gap height onClose padding side width'],
  ProgressBar: ['color height max track value width round'],
  ProgressRing: ['color max round size track value'],
  RadialLayout: ['clockwise radius start sweep'],
  RangePlot: [plot],
  RegisterBoxRules: ['classes conditions'],
  ReorderList: ['height onMove rowHeight width'],
  Row: [layout, 'mode'],
  Segmented: ['fontSize gap height lineHeight padding radius selectedTextColor selectionColor selectionMotion textInset wordWrap'],
  SegmentedBar: ['color direction gap height reverse thresholds track value vertical width round'],
  Selection: ['color mark radius'],
  Skeleton: ['color gap height width widths'],
  Slider: ['commitOnRelease onPreview'],
  StackedBar: ['height values width round'],
  Stat: ['color format height width'],
  StateView: ['buttonWidth height size width'],
  StatusDot: ['color size'],
  Style: ['duration immediate legacy recipe slots states style trackNative variant'],
  Surface: ['color hoverColor radius variant'],
  SwatchGroup: [choices],
  TableHeader: ['onDragStart onLayout onPreferenceChanged onSort onTablePreferenceChanged'],
  Tabs: ['button gap height onChange value width'],
  Tag: [badge, 'background classes color icon max point showZero width x y'],
  Timeline: ['capacity color finish gap height lanes start width'],
  TimerBar: [timer, 'id reverse vertical height width'],
  TimerIcon: [timer, sweep, 'icon size'],
  TimerRing: [timer, 'id size round'],
  TimerStack: [timer, 'capacity gap rowHeight up width reverse'],
  ToggleButton: [button, action, 'value width'],
  Tree: [view, 'expanded indent items onSelect'],
  ValidatedInput: ['hint live onCommit placeholder validate value width'],
  VirtualGrid: ['cellHeight columns gap height initialize maxCells maxColumns minWidth owner recycle render step width'],
  VirtualList: [list],
}

const tones = {
  tone: ['neutral', 'brand', 'success', 'warning', 'danger', 'info', 'violet', 'cyan'],
  variant: ['soft', 'solid', 'outline'],
}
const mode = ['wheel', 'channels']
const direction = ['left', 'right', 'up', 'down']
const values: Record<string, Record<string, (string | number)[]>> = {
  Badge: tones, Tag: tones, BadgeGroup: tones,
  Glow: {
    preset: ['halo', 'orbit', 'bloom', 'ant', 'pixel', 'button', 'autocast', 'proc'],
    shape: ['auto', 'square', 'rect', 'rounded', 'capsule', 'circle', 'ring', 'bar', 'icon'],
    side: ['outer', 'center', 'inner'],
    blend: ['BLEND', 'ADD'],
  },
  IconStrip: { direction },
  SegmentedBar: { direction },
  Meter: { absorbMode: ['clamp', 'overlay'] },
  ColorPicker: { mode },
  GradientPicker: { axis: ['HORIZONTAL', 'VERTICAL'], mode },
  Image: { fit: ['contain', 'cover', 'stretch'] },
}

const materialOptions = new Set((
  'ActionSlot Avatar Badge BadgeGroup Button Checkbox ChoiceTrigger ColorPicker ColorWheel ColumnChart CooldownOverlay ' +
  'EventTimeline Glow GradientPicker Heatmap IconButton IconSlot IconStrip IconToggle Image List Meter Navigation ' +
  'NumberStepper Popover ProgressBar ProgressRing RangePlot Segmented SegmentedBar Selection Skeleton Slider StackedBar ' +
  'StatusDot Surface Tag Timeline TimerBar TimerRing TimerIcon TimerStack ToggleButton VirtualList'
).split(' '))

export function componentOptions(name: string, variants: string[]) {
  const parts = fields[name]
  if (!Array.isArray(parts)) return
  const keys = parts.join(' ').split(' ')
  if (materialOptions.has(name)) keys.push('materials')
  if (['TimerBar', 'TimerStack', 'Meter', 'ProgressBar'].includes(name)) keys.push('texture', 'trackTexture')
  if (['TimerBar', 'TimerStack', 'TimerRing', 'EventTimeline'].includes(name)) keys.push('native')
  if (name === 'IconSlot') keys.push('mask', 'round')
  keys.sort()
  const enums = { ...values[name] }
  if (keys.includes('precision')) enums.precision = [0, 1, 2]
  if (keys.includes('variant') && variants.length) enums.variant = variants
  return keys.map(key => ({ key, values: enums[key] }))
}
