# LycheeUI 2.0.1 · API 索引 / API index

加载序号 / Build `20105` · 138 个 C 入口 / C entries · 140 个方法 / methods · 822 个选项 / options

从 [接入指南](agent-guide.md) 或 [English guide](agent-guide.en.md) 开始。点击签名查看实现。`L` 表示库，`ui` 表示 Context，`C` 表示 `ui.C`。用点调用工厂，用冒号调用实例方法。参数顺序来自 Lua 声明，是否可省略、回调及返回值见 [API](../API.md)。

Select a signature to open its definition. Use `node tools/agent.mts component Button` for one component, `options Button` for its named options and `api ui:Set` for context setters. Listed helpers include low-level methods. Consult the [contracts](../API.md) for defaults and ownership.

维护 / Maintenance · `node tools/check-docs.mjs --write`

## 基础与交互 · Controls

| 签名 / Signature | 选项 / Options |
| --- | --- |
| [`C.Badge(parent, text, options)`](../Runtime/Widgets/Badges.lua#L233) | `background` · `classes` · `color` · `font` · `height` · `icon` · `iconGap` · `iconSize` · `inset` · `materials` · `max` · `maxWidth` · `point` · `radius` · `showZero` · `tone` (neutral / brand / success / warning / danger / info / violet / cyan) · `variant` (soft / solid / outline) · `width` · `x` · `y` |
| [`C.BadgeGroup(parent, items, options)`](../Runtime/Widgets/Badges.lua#L309) | `font` · `gap` · `height` · `iconGap` · `iconSize` · `inset` · `materials` · `maxWidth` · `radius` · `rowGap` · `tone` (neutral / brand / success / warning / danger / info / violet / cyan) · `variant` (soft / solid / outline) · `width` |
| [`C.Button(parent, text, width, action, options)`](../Runtime/Widgets/Components.lua#L931) | `backed` · `classes` · `fontSize` · `height` · `hoverColor` · `hoverTextColor` · `lineHeight` · `materials` · `pressedColor` · `radius` · `recipe` · `selectedTextColor` · `selectionColor` · `selectionFill` · `selectionMark` · `surfaceColors` · `textColor` · `variant` (compact / ghost / primary / text / tonal) |
| [`C.Check(parent, label, onChange)`](../Runtime/Widgets/Components.lua#L1180) | — |
| [`C.CheckMark(parent, color)`](../Runtime/Widgets/Components.lua#L969) | — |
| [`C.Checkbox(parent, onChange, options)`](../Runtime/Widgets/Components.lua#L988) | `boxSize` · `materials` · `radius` · `size` |
| [`C.ChipGroup(parent, items, options)`](../Runtime/Widgets/Choices.lua#L109) | `button` · `columns` · `gap` · `height` · `minWidth` · `multiple` · `onChange` · `value` · `width` |
| [`C.Choice(parent, width, entries, onChange)`](../Runtime/Widgets/Components.lua#L1175) | — |
| [`C.ChoiceTrigger(parent, width, action, options)`](../Runtime/Widgets/Components.lua#L1159) | `backed` · `fontSize` · `height` · `hoverColor` · `hoverTextColor` · `lineHeight` · `materials` · `pressedColor` · `radius` · `selectedTextColor` · `selectionColor` · `selectionFill` · `selectionMark` · `surfaceColors` · `textColor` · `variant` (compact / ghost / primary / text / tonal) |
| [`C.Columns(list, columns, titleWidth)`](../Runtime/Widgets/Components.lua#L2263) | — |
| [`C.DefaultFont(label, size, flags, preserve)`](../Runtime/Widgets/Components.lua#L74) | — |
| [`C.DefaultLineHeight(label, height, singleLine, preserve)`](../Runtime/Widgets/Components.lua#L114) | — |
| [`C.Disclosure(parent, title, options)`](../Runtime/Widgets/Choices.lua#L200) | `arrow` · `bodyHeight` · `build` · `button` · `expanded` · `gap` · `height` · `onChange` · `width` |
| [`C.Draggable(frame, options)`](../Runtime/Widgets/Components.lua#L162) | `onStart` · `onStop` |
| [`C.Edit(parent, width, height, multiline, search, variant)`](../Runtime/Widgets/Components.lua#L1117) | — |
| [`C.EmptyState(parent, title, detail, options)`](../Runtime/Widgets/Widgets.lua#L1106) | `height` · `icon` · `width` |
| [`C.Field(parent, width, height, search, variant)`](../Runtime/Widgets/Components.lua#L1079) | — |
| [`C.Fill(parent, color, layer)`](../Runtime/Widgets/Components.lua#L155) | — |
| [`C.GameIcon(parent, size)`](../Runtime/Widgets/Components.lua#L2474) | — |
| [`C.Glyph(parent, kind, size, color)`](../Runtime/Widgets/Components.lua#L2479) | — |
| [`C.Header(parent, label, x, y, width, align)`](../Runtime/Widgets/Components.lua#L2464) | — |
| [`C.Icon(parent, size)`](../Runtime/Widgets/Components.lua#L2471) | — |
| [`C.IconButton(parent, icon, size, action, options)`](../Runtime/Widgets/Components.lua#L933) | `backed` · `classes` · `fontSize` · `height` · `hoverColor` · `hoverTextColor` · `iconSize` · `lineHeight` · `materials` · `pressedColor` · `radius` · `recipe` · `selectedTextColor` · `selectionColor` · `selectionFill` · `selectionMark` · `surfaceColors` · `textColor` · `variant` (compact / ghost / primary / text / tonal) |
| [`C.IconSlot(parent, name, options)`](../Runtime/Widgets/Widgets.lua#L1080) | `badge` · `badgeColor` · `badgePoint` · `cooldown` · `count` · `countPoint` · `glow` · `mask` · `materials` · `round` · `size` · `style` |
| [`C.IconStrip(parent, capacity, options)`](../Runtime/Widgets/Widgets.lua#L975) | `badgeColor` · `badgePoint` · `countPoint` · `direction` (left / right / up / down) · `gap` · `items` · `materials` · `overflow` · `overflowBackground` · `overflowColor` · `overflowFormat` · `size` · `styles` |
| [`C.IconToggle(parent, off, on, onChange, options)`](../Runtime/Widgets/Widgets.lua#L536) | `backed` · `classes` · `fontSize` · `height` · `hoverColor` · `hoverTextColor` · `iconSize` · `lineHeight` · `materials` · `pressedColor` · `radius` · `recipe` · `selectedTextColor` · `selectionColor` · `selectionFill` · `selectionMark` · `size` · `surfaceColors` · `textColor` · `value` · `variant` (compact / ghost / primary / text / tonal) |
| [`C.List(parent, width, height, rowHeight, onSelect, onHover, options)`](../Runtime/Widgets/Components.lua#L1484) | `batchSize` · `flowText` · `initializeRow` · `materials` · `onGeometryChanged` · `onRowRelease` · `recipe` · `recycleRows` · `rowTextResolver` · `timeBudgetMs` |
| [`C.Modal(parent, width, height, title, onClose)`](../Runtime/Widgets/Components.lua#L2700) | — |
| [`C.Navigation(parent, text, width, action, iconName, options)`](../Runtime/Widgets/Components.lua#L2659) | `backed` · `classes` · `fontSize` · `height` · `hoverColor` · `hoverTextColor` · `lineHeight` · `materials` · `pressedColor` · `radius` · `recipe` · `selectedTextColor` · `selectionColor` · `selectionFill` · `selectionMark` · `surfaceColors` · `textColor` · `variant` |
| [`C.Notice(parent, width, onClose)`](../Runtime/Widgets/Components.lua#L1020) | — |
| [`C.Number(parent, width, height, onChange)`](../Runtime/Widgets/Components.lua#L1151) | — |
| [`C.NumberStepper(parent, options)`](../Runtime/Widgets/Widgets.lua#L561) | `buttonWidth` · `format` · `materials` · `max` · `min` · `onChange` · `step` · `value` · `width` |
| [`C.Pagination(parent, options)`](../Runtime/Widgets/Choices.lua#L236) | `height` · `onChange` · `pages` · `value` · `width` |
| [`C.Panel(parent, color, radius, inset, layer)`](../Runtime/Widgets/Components.lua#L438) | — |
| [`C.ProgressBar(parent, options)`](../Runtime/Widgets/Widgets.lua#L201) | `color` · `height` · `materials` · `max` · `round` · `texture` · `track` · `trackTexture` · `value` · `width` |
| [`C.ProgressRing(parent, options)`](../Runtime/Widgets/Widgets.lua#L282) | `color` · `materials` · `max` · `round` · `size` · `track` · `value` |
| [`C.RefreshFonts()`](../Runtime/Widgets/Components.lua#L131) | — |
| [`C.ScrollBar(parent)`](../Runtime/Widgets/Components.lua#L1229) | — |
| [`C.SearchBox(parent, width, placeholder, onChange)`](../Runtime/Widgets/Widgets.lua#L591) | — |
| [`C.Segmented(parent, width, entries, onChange, options)`](../Runtime/Widgets/Components.lua#L2608) | `fontSize` · `gap` · `height` · `lineHeight` · `materials` · `padding` · `radius` · `selectedTextColor` · `selectionColor` · `selectionMotion` · `textInset` · `wordWrap` |
| [`C.SegmentedBar(parent, count, options)`](../Runtime/Widgets/Widgets.lua#L436) | `color` · `direction` (left / right / up / down) · `gap` · `height` · `materials` · `reverse` · `round` · `thresholds` · `track` · `value` · `vertical` · `width` |
| [`C.Selection(parent, options)`](../Runtime/Widgets/Components.lua#L1260) | `color` · `mark` · `materials` · `radius` |
| [`C.SetFont(label, size, flags)`](../Runtime/Widgets/Components.lua#L122) | — |
| [`C.SetLineHeight(label, height, singleLine)`](../Runtime/Widgets/Components.lua#L123) | — |
| [`C.SetTextStyle(label, role, singleLine)`](../Runtime/Widgets/Components.lua#L124) | — |
| [`C.Shadow(parent, radius)`](../Runtime/Widgets/Components.lua#L518) | — |
| [`C.Slider(parent, width, min, max, step, onChange, options)`](../Runtime/Widgets/Components.lua#L2504) | `commitOnRelease` · `materials` · `onPreview` |
| [`C.Sprite(parent, name, width, height, tint)`](../Runtime/Widgets/Widgets.lua#L116) | — |
| [`C.StackedBar(parent, colors, options)`](../Runtime/Widgets/Widgets.lua#L501) | `height` · `materials` · `round` · `values` · `width` |
| [`C.Stat(parent, title, value, options)`](../Runtime/Widgets/Widgets.lua#L613) | `color` · `format` · `height` · `width` |
| [`C.Surface(parent, options)`](../Runtime/Widgets/Components.lua#L948) | `color` · `hoverColor` · `materials` · `radius` · `variant` (floating) |
| [`C.SwatchGroup(parent, items, options)`](../Runtime/Widgets/Choices.lua#L110) | `button` · `columns` · `gap` · `height` · `minWidth` · `multiple` · `onChange` · `value` · `width` |
| [`C.TableHeader(parent, definitions, options)`](../Runtime/Widgets/Components.lua#L2278) | `onDragStart` · `onLayout` · `onPreferenceChanged` · `onSort` · `onTablePreferenceChanged` |
| [`C.Tabs(parent, items, options)`](../Runtime/Widgets/Choices.lua#L151) | `button` · `gap` · `height` · `onChange` · `value` · `width` |
| [`C.Tag(parent, text, options)`](../Runtime/Widgets/Badges.lua#L233) | `background` · `classes` · `color` · `font` · `height` · `icon` · `iconGap` · `iconSize` · `inset` · `materials` · `max` · `maxWidth` · `point` · `radius` · `showZero` · `tone` (neutral / brand / success / warning / danger / info / violet / cyan) · `variant` (soft / solid / outline) · `width` · `x` · `y` |
| [`C.Text(parent, text, size, color, width, lineHeight)`](../Runtime/Widgets/Components.lua#L147) | — |
| [`C.ToggleButton(parent, text, onChange, options)`](../Runtime/Widgets/Widgets.lua#L529) | `backed` · `classes` · `fontSize` · `height` · `hoverColor` · `hoverTextColor` · `lineHeight` · `materials` · `pressedColor` · `radius` · `recipe` · `selectedTextColor` · `selectionColor` · `selectionFill` · `selectionMark` · `surfaceColors` · `textColor` · `value` · `variant` (compact / ghost / primary / text / tonal) · `width` |
| [`C.Tooltip(parent, width)`](../Runtime/Widgets/Components.lua#L2677) | — |
| [`C.VirtualList(parent, width, height, rowHeight, onSelect, onHover, options)`](../Runtime/Widgets/Components.lua#L2253) | `batchSize` · `flowText` · `initializeRow` · `materials` · `onGeometryChanged` · `onRowRelease` · `recipe` · `recycleRows` · `rowTextResolver` · `timeBudgetMs` |

## 布局与样式 · Layout and styling

| 签名 / Signature | 选项 / Options |
| --- | --- |
| [`C.ApplyElement(target)`](../Runtime/Styles/Elements.lua#L992) | — |
| [`C.Box(target, spec)`](../Runtime/Layout/Layouts.lua#L1145) | `align` · `anchor` · `basis` · `classes` · `conditions` · `content` · `direction` · `fit` · `flowWrap` · `gap` · `grow` · `height` · `includeHidden` · `items` · `justify` · `layout` · `lineGap` · `manageHeight` · `managePoints` · `manageWidth` · `maxHeight` · `maxWidth` · `minHeight` · `minWidth` · `onLayout` · `padding` · `paddingBottom` · `paddingLeft` · `paddingRight` · `paddingTop` · `participate` · `reserve` · `shrink` · `track` · `width` · `x` · `y` |
| [`C.Classes(target, classes, slots)`](../Runtime/Styles/Elements.lua#L840) | — |
| [`C.ClearBoxRules(target)`](../Runtime/Styles/Elements.lua#L982) | — |
| [`C.Column(parent, items, options)`](../Runtime/Layout/Layouts.lua#L1102) | `align` · `anchor` · `direction` · `flowWrap` · `gap` · `height` · `includeHidden` · `justify` · `lineGap` · `manageHeight` · `manageWidth` · `maxHeight` · `maxWidth` · `minHeight` · `minWidth` · `mode` · `onLayout` · `padding` · `track` · `width` · `x` · `y` |
| [`C.Container(target, name, options)`](../Runtime/Layout/Responsive.lua#L522) | `left` · `right` |
| [`C.DefaultTextStyle(target, defaults)`](../Runtime/Styles/Styles.lua#L704) | — |
| [`C.Element(target, id, options)`](../Runtime/Styles/Elements.lua#L916) | `classes` · `key` · `owner` · `rowElementKey` · `rowElementState` · `rowSlots` · `rowTemplate` · `scope` · `slots` · `stateOwner` · `template` · `variant` |
| [`C.ElementValue(target, slot, key, fallback)`](../Runtime/Styles/Elements.lua#L1010) | — |
| [`C.ExplainLayout(target)`](../Runtime/Layout/Responsive.lua#L624) | — |
| [`C.FixedFontPreserve(target)`](../Runtime/Styles/Styles.lua#L609) | — |
| [`C.FixedValue(target, key, fallback)`](../Runtime/Styles/Styles.lua#L745) | — |
| [`C.Group(host, name)`](../Runtime/Styles/Styles.lua#L920) | — |
| [`C.InvalidateContainer(target)`](../Runtime/Layout/Responsive.lua#L548) | — |
| [`C.InvalidateLayout(target, reason)`](../Runtime/Layout/Responsive.lua#L602) | — |
| [`C.InvalidateTextMetrics(label)`](../Runtime/Layout/Layouts.lua#L101) | — |
| [`C.LayoutValue(target, key, fallback)`](../Runtime/Layout/Responsive.lua#L572) | — |
| [`C.MeasureText(label, text)`](../Runtime/Layout/Layouts.lua#L105) | — |
| [`C.MeasureTextWidth(label, text)`](../Runtime/Layout/Layouts.lua#L106) | — |
| [`C.OwnsStyle(host, slot, key, value)`](../Runtime/Styles/Styles.lua#L818) | — |
| [`C.ProtectStyle(host)`](../Runtime/Styles/Styles.lua#L916) | — |
| [`C.ReadStyleValue(target, key)`](../Runtime/Styles/Styles.lua#L551) | — |
| [`C.RebindLayout(target)`](../Runtime/Layout/Responsive.lua#L543) | — |
| [`C.RefreshGroups(host)`](../Runtime/Styles/Styles.lua#L937) | — |
| [`C.RefreshLayouts()`](../Runtime/Layout/Layouts.lua#L1103) | — |
| [`C.RegisterBoxRules(target, spec)`](../Runtime/Styles/Elements.lua#L966) | `classes` · `conditions` |
| [`C.RekeyElement(target, key, template)`](../Runtime/Styles/Elements.lua#L917) | — |
| [`C.ReleaseBox(target)`](../Runtime/Layout/Responsive.lua#L583) | — |
| [`C.ReleaseContainer(target)`](../Runtime/Layout/Responsive.lua#L534) | — |
| [`C.ReleaseElement(target)`](../Runtime/Styles/Elements.lua#L942) | — |
| [`C.ResolveElementReference(target, reference, root)`](../Runtime/Styles/Elements.lua#L831) | — |
| [`C.Row(parent, items, options)`](../Runtime/Layout/Layouts.lua#L1101) | `align` · `anchor` · `direction` · `flowWrap` · `gap` · `height` · `includeHidden` · `justify` · `lineGap` · `manageHeight` · `manageWidth` · `maxHeight` · `maxWidth` · `minHeight` · `minWidth` · `mode` · `onLayout` · `padding` · `track` · `width` · `x` · `y` |
| [`C.SetElementState(target, name, value)`](../Runtime/Styles/Elements.lua#L993) | — |
| [`C.SetGroupState(host, name, value)`](../Runtime/Styles/Styles.lua#L926) | — |
| [`C.SetPoint(target, point, relative, relativePoint, x, y)`](../Runtime/Styles/Styles.lua#L705) | — |
| [`C.SharedElementValue(target, key)`](../Runtime/Styles/Styles.lua#L744) | — |
| [`C.Style(host, options)`](../Runtime/Styles/Styles.lua#L1481) | `duration` · `immediate` · `legacy` · `recipe` · `slots` · `states` · `style` · `trackNative` · `variant` |
| [`C.ValidateStyleTarget(target, key)`](../Runtime/Styles/Styles.lua#L592) | — |

## 媒体与动效 · Media and effects

| 签名 / Signature | 选项 / Options |
| --- | --- |
| [`C.ActionSlot(parent, options)`](../Runtime/Widgets/MediaWidgets.lua#L266) | `background` · `badge` · `badgeColor` · `badgePoint` · `binding` · `bindingPoint` · `border` · `cooldown` · `count` · `countPoint` · `crop` · `disabled` · `file` · `glow` · `inset` · `mask` · `materials` · `radius` · `size` |
| [`C.Avatar(parent, options)`](../Runtime/Widgets/MediaWidgets.lua#L120) | `background` · `color` · `file` · `font` · `initials` · `materials` · `size` · `status` |
| [`C.Glow(host, options)`](../Runtime/Graphics/Glow.lua#L714) | `blend` (BLEND / ADD) · `color` · `duration` · `intensity` · `key` · `level` · `materials` · `offset` · `once` · `overlay` · `preset` (halo / orbit / bloom / ant / pixel / button / autocast / proc) · `radius` · `shape` (auto / square / rect / rounded / capsule / circle / ring / bar / icon) · `side` (outer / center / inner) · `size` · `speed` · `static` · `width` |
| [`C.Image(parent, options)`](../Runtime/Widgets/MediaWidgets.lua#L66) | `crop` · `file` · `fit` (contain / cover / stretch) · `focusX` · `focusY` · `height` · `mask` · `materials` · `round` · `sourceHeight` · `sourceWidth` · `sprite` · `tint` · `width` |
| [`C.StatusDot(parent, options)`](../Runtime/Widgets/MediaWidgets.lua#L91) | `color` · `materials` · `size` |

## 数据与计时 · Data and time

| 签名 / Signature | 选项 / Options |
| --- | --- |
| [`C.ColumnChart(parent, options)`](../Runtime/Widgets/Charts.lua#L354) | `capacity` · `color` · `gap` · `height` · `materials` · `max` · `min` · `stroke` · `values` · `width` |
| [`C.CommandPalette(parent, options)`](../Runtime/Widgets/Collections.lua#L292) | `height` · `items` · `match` · `onSelect` · `placeholder` · `rowHeight` · `width` |
| [`C.CooldownOverlay(parent, options)`](../Runtime/Widgets/Timers.lua#L960) | `animate` · `color` · `font` · `id` · `imminent` · `materials` · `native` · `precision` (0 / 1 / 2) · `round` · `showTime` · `timers` · `track` · `warning` |
| [`C.DataTable(parent, columns, options)`](../Runtime/Widgets/Collections.lua#L82) | `format` · `height` · `onPreferenceChanged` · `onSort` · `rowHeight` · `rows` · `width` |
| [`C.EventTimeline(parent, options)`](../Runtime/Widgets/Timers.lua#L1056) | `animate` · `capacity` · `color` · `font` · `gap` · `height` · `imminent` · `itemSize` · `lanes` · `materials` · `native` · `precision` (0 / 1 / 2) · `reverse` · `showTime` · `timers` · `track` · `vertical` · `warning` · `width` · `window` |
| [`C.Heatmap(parent, options)`](../Runtime/Widgets/Charts.lua#L412) | `cold` · `columns` · `gap` · `height` · `hot` · `materials` · `rows` · `width` |
| [`C.LogView(parent, options)`](../Runtime/Widgets/Collections.lua#L348) | `capacity` · `color` · `font` · `height` · `rowHeight` · `width` |
| [`C.Meter(parent, options)`](../Runtime/Widgets/Charts.lua#L252) | `absorb` · `absorbColor` · `absorbMode` (clamp / overlay) · `color` · `forecast` · `gain` · `height` · `loss` · `marker` · `materials` · `reverse` · `texture` · `thickness` · `threshold` · `ticks` · `total` · `track` · `trackTexture` · `value` · `vertical` · `width` |
| [`C.RangePlot(parent, options)`](../Runtime/Widgets/Charts.lua#L355) | `capacity` · `color` · `gap` · `height` · `materials` · `max` · `min` · `stroke` · `values` · `width` |
| [`C.Timeline(parent, options)`](../Runtime/Widgets/Charts.lua#L466) | `capacity` · `color` · `finish` · `gap` · `height` · `lanes` · `materials` · `start` · `width` |
| [`C.TimerBar(parent, options)`](../Runtime/Widgets/Timers.lua#L942) | `animate` · `color` · `font` · `height` · `id` · `imminent` · `materials` · `native` · `precision` (0 / 1 / 2) · `reverse` · `showTime` · `texture` · `timers` · `track` · `trackTexture` · `vertical` · `warning` · `width` |
| [`C.TimerIcon(parent, options)`](../Runtime/Widgets/Timers.lua#L952) | `animate` · `color` · `font` · `icon` · `id` · `imminent` · `materials` · `native` · `precision` (0 / 1 / 2) · `round` · `showTime` · `size` · `timers` · `track` · `warning` |
| [`C.TimerRing(parent, options)`](../Runtime/Widgets/Timers.lua#L947) | `animate` · `color` · `font` · `id` · `imminent` · `materials` · `native` · `precision` (0 / 1 / 2) · `round` · `showTime` · `size` · `timers` · `track` · `warning` |
| [`C.TimerStack(parent, options)`](../Runtime/Widgets/Timers.lua#L981) | `animate` · `capacity` · `color` · `font` · `gap` · `imminent` · `materials` · `native` · `precision` (0 / 1 / 2) · `reverse` · `rowHeight` · `showTime` · `texture` · `timers` · `track` · `trackTexture` · `up` · `warning` · `width` |
| [`C.Tree(parent, options)`](../Runtime/Widgets/Collections.lua#L247) | `expanded` · `height` · `indent` · `items` · `onSelect` · `rowHeight` · `width` |
| [`C.VirtualGrid(parent, o)`](../Runtime/Widgets/VirtualGrid.lua#L135) | `cellHeight` · `columns` · `gap` · `height` · `initialize` · `maxCells` · `maxColumns` · `minWidth` · `owner` · `recycle` · `render` · `step` · `width` |

## 表单和反馈 · Forms and feedback

| 签名 / Signature | 选项 / Options |
| --- | --- |
| [`C.ColorPicker(parent, options)`](../Runtime/Widgets/Settings.lua#L544) | `alpha` · `brightnessLabel` · `materials` · `mode` (wheel / channels) · `onChange` · `onInput` · `opacityLabel` · `round` · `value` · `width` |
| [`C.ColorWheel(parent, options)`](../Runtime/Widgets/ColorWheel.lua#L113) | `materials` · `onChange` · `onInput` · `size` · `value` |
| [`C.ConfirmDialog(parent, options)`](../Runtime/Widgets/Feedback.lua#L140) | `accept` · `buttonWidth` · `cancel` · `height` · `width` |
| [`C.Delta(parent, options)`](../Runtime/Widgets/Feedback.lua#L111) | `align` · `baseline` · `down` · `flat` · `font` · `format` · `height` · `inverse` · `up` · `value` · `width` |
| [`C.FormRow(parent, title, control, options)`](../Runtime/Widgets/Feedback.lua#L84) | `detail` · `gap` · `height` · `width` |
| [`C.GradientPicker(parent, options)`](../Runtime/Widgets/Settings.lua#L691) | `alpha` · `axis` (HORIZONTAL / VERTICAL) · `brightnessLabel` · `first` · `from` · `last` · `materials` · `mode` (wheel / channels) · `onChange` · `onInput` · `opacityLabel` · `round` · `swap` · `to` · `width` |
| [`C.IconPicker(parent, items, options)`](../Runtime/Widgets/Settings.lua#L255) | `empty` · `onChange` · `placeholder` · `rows` · `search` · `value` · `width` |
| [`C.KeyRecorder(parent, options)`](../Runtime/Widgets/Settings.lua#L331) | `onChange` · `placeholder` · `prompt` · `value` · `width` |
| [`C.MultiSelect(parent, items, options)`](../Runtime/Widgets/Settings.lua#L254) | `empty` · `onChange` · `placeholder` · `rows` · `search` · `value` · `width` |
| [`C.NotificationQueue(parent, options)`](../Runtime/Widgets/Overlays.lua#L255) | `capacity` · `duration` · `pauseOnHover` · `width` |
| [`C.Popover(anchor, options)`](../Runtime/Widgets/Overlays.lua#L78) | `align` · `dismissOutside` · `gap` · `height` · `materials` · `onClose` · `padding` · `side` · `width` |
| [`C.RadialLayout(parent, items, options)`](../Runtime/Widgets/Settings.lua#L957) | `clockwise` · `radius` · `start` · `sweep` |
| [`C.ReorderList(parent, groups, options)`](../Runtime/Widgets/Settings.lua#L914) | `height` · `onMove` · `rowHeight` · `width` |
| [`C.Skeleton(parent, options)`](../Runtime/Widgets/Feedback.lua#L210) | `color` · `gap` · `height` · `materials` · `width` · `widths` |
| [`C.Snap(value, step, tolerance, origin)`](../Runtime/Widgets/Settings.lua#L948) | — |
| [`C.StateView(parent, options)`](../Runtime/Widgets/Feedback.lua#L187) | `buttonWidth` · `height` · `size` · `width` |
| [`C.ValidatedInput(parent, options)`](../Runtime/Widgets/Feedback.lua#L56) | `hint` · `live` · `onCommit` · `placeholder` · `validate` · `value` · `width` |

## 原生控件 · Native controls

| 签名 / Signature | 选项 / Options |
| --- | --- |
| [`C.NativeButton(button, options)`](../Runtime/Widgets/Native.lua#L321) | `minWidth` · `onLost` · `owner` · `restoreShown` · `text` |
| [`C.NativeFrame(region, parent, options)`](../Runtime/Widgets/Native.lua#L201) | `onLost` · `owner` · `restoreShown` |
| [`C.NativeInput(shell, box, options)`](../Runtime/Widgets/Native.lua#L207) | `container` · `contentInset` · `hide` · `onLost` · `owner` · `padding` · `restoreShown` · `scripts` · `textInsets` |

## 库 · Library

- [`L.CompileUtilities(directory, compiled, stats)`](../Runtime/Styles/Elements.lua#L214)
- [`L.RGB(hex, alpha)`](../Runtime/Styles/Theme.lua#L4)
- [`L.ResolveRecipeValue(value, field, theme, scale)`](../Runtime/Styles/Styles.lua#L356)
- [`L.ResolveRecipes(defaults, overrides)`](../Runtime/Styles/Styles.lua#L292)
- [`L.ResolveStyleValue(value, field, theme, scale)`](../Runtime/Styles/Styles.lua#L356)
- [`L.ResolveStyleVariant(rule, name)`](../Runtime/Styles/Styles.lua#L370)
- [`L.ResolveTheme(overrides, extraDefaults)`](../Runtime/Styles/Theme.lua#L223)
- [`L.SameRecipes(a, b, oldTheme, newTheme)`](../Runtime/Styles/Styles.lua#L380)
- [`L.StyleField(property, value)`](../Runtime/Styles/Styles.lua#L346)
- [`L.ValidateStyleRule(rule, theme, definition, inheritedConditions)`](../Runtime/Styles/Elements.lua#L431)
- [`L.ValidateStyleValue(property, value, theme)`](../Runtime/Styles/Styles.lua#L452)
- [`L:CreateClientGate(api)`](../Runtime/Core/ClientGate.lua#L14)
- [`L:CreateContext(options)`](../Runtime/Core/Core.lua#L27)
- [`L:GetClientProduct(interface)`](../Runtime/Core/ClientGate.lua#L11)
- [`L:GetColorSchema(extraDefaults)`](../Runtime/Styles/Theme.lua#L312)
- [`L:GetElementField(path, defaults)`](../Runtime/Styles/Elements.lua#L485)
- [`L:GetElementSchema(defaults, id, paths)`](../Runtime/Styles/Elements.lua#L525)
- [`L:GetMaterialSchema()`](../Runtime/Graphics/Materials.lua#L65)
- [`L:GetPaletteCatalog()`](../Runtime/Styles/Theme.lua#L115)
- [`L:GetSpriteInfo(name)`](../Runtime/Graphics/Atlas.lua#L41)
- [`L:GetStyleField(path, defaults)`](../Runtime/Styles/Styles.lua#L434)
- [`L:GetStyleSchema(defaults, paths)`](../Runtime/Styles/Styles.lua#L424)
- [`L:GetThemeField(key, extraDefaults)`](../Runtime/Styles/Theme.lua#L291)
- [`L:GetThemeSchema(extraDefaults)`](../Runtime/Styles/Theme.lua#L297)
- [`L:GetTypographySchema(extraDefaults)`](../Runtime/Styles/Theme.lua#L307)
- [`L:GetUtilityCatalog()`](../Runtime/Styles/Elements.lua#L145)
- [`L:ListElementDefinitions(defaults, scope)`](../Runtime/Styles/Elements.lua#L538)
- [`L:RegisterCompiledStyles(addon, abi, rows, aliases, predicates)`](../Runtime/Styles/Elements.lua#L160)
- [`L:ValidateElements(overrides, defaults, theme, directory, compiler)`](../Runtime/Styles/Elements.lua#L443)
- [`L:ValidateRecipes(overrides, defaults, theme)`](../Runtime/Styles/Styles.lua#L501)
- [`L:ValidateTheme(values, extraDefaults)`](../Runtime/Styles/Theme.lua#L332)
- [`L:ValidateUtilities(directory, theme, compiler)`](../Runtime/Styles/Elements.lua#L434)

## 上下文 · Context

- [`ui:ApplyElements(scope)`](../Runtime/Styles/Elements.lua#L1000)
- [`ui:BatchTimers(fn, ...)`](../Runtime/Widgets/Timers.lua#L342)
- [`ui:BindColor(target, key, writer)`](../Runtime/Styles/Theme.lua#L431)
- [`ui:BindMaterials(host, kind, parts, overrides, writer)`](../Runtime/Graphics/Materials.lua#L644)
- [`ui:BindTokens(host, keys, write)`](../Runtime/Styles/Tokens.lua#L45)
- [`ui:CancelUpdate(key)`](../Runtime/Layout/Responsive.lua#L174)
- [`ui:ClearFocus()`](../Runtime/Core/Core.lua#L137)
- [`ui:ClearMaterials(host)`](../Runtime/Graphics/Materials.lua#L543)
- [`ui:ClearUpdates()`](../Runtime/Layout/Responsive.lua#L188)
- [`ui:CloseMenu()`](../Runtime/Widgets/Menu.lua#L193)
- [`ui:CloseMenuFor(anchor)`](../Runtime/Widgets/Menu.lua#L194)
- [`ui:Color(region, color)`](../Runtime/Core/Core.lua#L127)
- [`ui:CreateTimerSet()`](../Runtime/Widgets/Timers.lua#L324)
- [`ui:FlushLayouts()`](../Runtime/Layout/Responsive.lua#L395)
- [`ui:FlushUpdates()`](../Runtime/Layout/Responsive.lua#L228)
- [`ui:GetArcSheet()`](../Runtime/Graphics/Atlas.lua#L84)
- [`ui:GetElementField(path)`](../Runtime/Styles/Elements.lua#L998)
- [`ui:GetElementSchema(id, paths)`](../Runtime/Styles/Elements.lua#L999)
- [`ui:GetElementValue(id, slot, key, fallback, businessKey, variant)`](../Runtime/Styles/Elements.lua#L1021)
- [`ui:GetFontSize(value)`](../Runtime/Core/Core.lua#L68)
- [`ui:GetLineHeight(value)`](../Runtime/Core/Core.lua#L74)
- [`ui:GetMaskPath(r)`](../Runtime/Widgets/Components.lua#L2740)
- [`ui:GetMaterial(host, slot)`](../Runtime/Graphics/Materials.lua#L678)
- [`ui:GetMenu()`](../Runtime/Widgets/Menu.lua#L195)
- [`ui:GetMenuAnchor()`](../Runtime/Widgets/Menu.lua#L196)
- [`ui:GetMenuElementKey(anchor, value)`](../Runtime/Widgets/Menu.lua#L36)
- [`ui:GetMenuOwnerKey(anchor)`](../Runtime/Widgets/Menu.lua#L30)
- [`ui:GetSpriteInfo(name)`](../Runtime/Graphics/Atlas.lua#L46)
- [`ui:GetStyleStats()`](../Runtime/Styles/Elements.lua#L210)
- [`ui:GetThemeField(key)`](../Runtime/Styles/Theme.lua#L296)
- [`ui:GetToken(key)`](../Runtime/Core/Core.lua#L66)
- [`ui:Hex(color)`](../Runtime/Core/Core.lua#L133)
- [`ui:Hide()`](../Runtime/Core/Core.lua#L143)
- [`ui:IsHiding()`](../Runtime/Core/Core.lua#L103)
- [`ui:IsMenuHovered(anchor)`](../Runtime/Widgets/Menu.lua#L198)
- [`ui:IsMenuOpen(anchor)`](../Runtime/Widgets/Menu.lua#L197)
- [`ui:IsReducedMotion()`](../Runtime/Core/Core.lua#L99)
- [`ui:LeaveRow(row)`](../Runtime/Core/Core.lua#L171)
- [`ui:OpenMenu(anchor, items, onPick, options)`](../Runtime/Widgets/Menu.lua#L147)
- [`ui:QueueUpdate(key, writer, a, b, c)`](../Runtime/Layout/Responsive.lua#L156)
- [`ui:RefreshFontRules()`](../Runtime/Styles/Styles.lua#L1504)
- [`ui:RegisterAtlas(file, width, height, regions, tintable)`](../Runtime/Graphics/Atlas.lua#L54)
- [`ui:RegisterComponent(name, build)`](../Runtime/Widgets/Widgets.lua#L20)
- [`ui:ReleaseGlows(host)`](../Runtime/Graphics/Glow.lua#L741)
- [`ui:ReleaseNativeControls()`](../Runtime/Widgets/Native.lua#L379)
- [`ui:ReleaseRow(row)`](../Runtime/Core/Core.lua#L167)
- [`ui:ResetColors()`](../Runtime/Styles/Theme.lua#L551)
- [`ui:ResetTokens()`](../Runtime/Styles/Tokens.lua#L309)
- [`ui:ResolveElementValue(id, slot, key, fallback, businessKey, variant)`](../Runtime/Styles/Elements.lua#L1022)
- [`ui:ResolveListElementHeight(list, key, fallback, row, index)`](../Runtime/Styles/Elements.lua#L731)
- [`ui:ResolveValue(value)`](../Runtime/Core/Core.lua#L67)
- [`ui:Resume()`](../Runtime/Core/Core.lua#L154)
- [`ui:RoundIcon(icon, texture)`](../Runtime/Widgets/Components.lua#L2744)
- [`ui:SetColors(changes)`](../Runtime/Styles/Theme.lua#L550)
- [`ui:SetFont(path, scale)`](../Runtime/Core/Core.lua#L82)
- [`ui:SetGameAtlas(icon, name, fallback)`](../Runtime/Widgets/Components.lua#L2776)
- [`ui:SetGameTexture(icon, file, left, right, top, bottom)`](../Runtime/Widgets/Components.lua#L2771)
- [`ui:SetIconState(icon, selected, hovered)`](../Runtime/Widgets/Components.lua#L2793)
- [`ui:SetMaterial(host, slot, source, state)`](../Runtime/Graphics/Materials.lua#L670)
- [`ui:SetMaterialState(host, state)`](../Runtime/Graphics/Materials.lua#L536)
- [`ui:SetMaterials(patch)`](../Runtime/Graphics/Materials.lua#L563)
- [`ui:SetSprite(texture, name, force)`](../Runtime/Graphics/Atlas.lua#L71)
- [`ui:SetText(region, value)`](../Runtime/Core/Core.lua#L108)
- [`ui:SetTokens(patch)`](../Runtime/Styles/Tokens.lua#L238)
- [`ui:SetWindow(frame)`](../Runtime/Core/Core.lua#L161)
- [`ui:UnbindColor(target)`](../Runtime/Styles/Theme.lua#L439)
- [`ui:UnbindMaterials(host)`](../Runtime/Graphics/Materials.lua#L550)
- [`ui:UnbindTokens(host)`](../Runtime/Styles/Tokens.lua#L59)

## 动画 · Motion

- [`ui.Motion:Alpha(region, target, duration, initial, finished)`](../Runtime/Core/Motion.lua#L423)
- [`ui.Motion:Busy(region, enabled)`](../Runtime/Core/Motion.lua#L308)
- [`ui.Motion:CapturePosition()`](../Runtime/Core/Motion.lua#L499)
- [`ui.Motion:Color(panel, target, duration)`](../Runtime/Core/Motion.lua#L446)
- [`ui.Motion:Count()`](../Runtime/Core/Motion.lua#L346)
- [`ui.Motion:FinishPlacement(region)`](../Runtime/Core/Motion.lua#L263)
- [`ui.Motion:FinishRect(region)`](../Runtime/Core/Motion.lua#L303)
- [`ui.Motion:IsRunning(key)`](../Runtime/Core/Motion.lua#L170)
- [`ui.Motion:OwnerHidden(owner)`](../Runtime/Core/Motion.lua#L109)
- [`ui.Motion:Presence(shown, finished)`](../Runtime/Core/Motion.lua#L519)
- [`ui.Motion:Rect(region, x, y, width, height, duration)`](../Runtime/Core/Motion.lua#L271)
- [`ui.Motion:Reveal(region, point, parent, relative, x, y, dx, dy, duration)`](../Runtime/Core/Motion.lua#L216)
- [`ui.Motion:Selection(region, selected, duration)`](../Runtime/Core/Motion.lua#L473)
- [`ui.Motion:SetPresence(p)`](../Runtime/Core/Motion.lua#L503)
- [`ui.Motion:Spin(region, enabled, period)`](../Runtime/Core/Motion.lua#L196)
- [`ui.Motion:Start(key, job, onStop)`](../Runtime/Core/Motion.lua#L157)
- [`ui.Motion:Stop(key, keepRect)`](../Runtime/Core/Motion.lua#L171)
- [`ui.Motion:StopAll(keepPersistent)`](../Runtime/Core/Motion.lua#L586)
- [`ui.Motion:StopPresence()`](../Runtime/Core/Motion.lua#L518)
- [`ui.Motion:Switch(region, from, to)`](../Runtime/Core/Motion.lua#L533)
- [`ui.Motion:Tick(elapsed, now)`](../Runtime/Core/Motion.lua#L409)
- [`ui.Motion:UpdateTokens(changed)`](../Runtime/Core/Motion.lua#L552)
- [`ui.Motion:Waiting(region, enabled)`](../Runtime/Core/Motion.lua#L324)

## 客户端 · Client Gate

- [`ui.Client:Animation(group, kind, target)`](../Runtime/Core/ClientGate.lua#L138)
- [`ui.Client:AtlasInfo(name)`](../Runtime/Core/ClientGate.lua#L205)
- [`ui.Client:ConfirmLabels()`](../Runtime/Core/ClientGate.lua#L33)
- [`ui.Client:Cursor()`](../Runtime/Core/ClientGate.lua#L188)
- [`ui.Client:Desaturate(icon, value)`](../Runtime/Core/ClientGate.lua#L214)
- [`ui.Client:Desaturated(icon)`](../Runtime/Core/ClientGate.lua#L211)
- [`ui.Client:Has(capability, target)`](../Runtime/Core/ClientGate.lua#L101)
- [`ui.Client:MouseDown(button)`](../Runtime/Core/ClientGate.lua#L192)
- [`ui.Client:Now()`](../Runtime/Core/ClientGate.lua#L200)
- [`ui.Client:ProbeTextureAlpha(texture)`](../Runtime/Core/ClientGate.lua#L184)
- [`ui.Client:ProfileClock()`](../Runtime/Core/ClientGate.lua#L204)
- [`ui.Client:Rate(plan, group, rate)`](../Runtime/Core/ClientGate.lua#L169)
- [`ui.Client:RunTrack(region, slot, plan, configure, ...)`](../Runtime/Core/ClientGate.lua#L176)
- [`ui.Client:ScreenSize()`](../Runtime/Core/ClientGate.lua#L196)
- [`ui.Client:Slice(texture, cut, top, right, bottom)`](../Runtime/Core/ClientGate.lua#L128)
- [`ui.Client:Track(region, slot, first, second, third)`](../Runtime/Core/ClientGate.lua#L157)
- [`ui.Client:Unsnap(texture)`](../Runtime/Core/ClientGate.lua#L133)
