# 2.0.1 画面与交互验收 · Emulator gallery

构建 20105 在 Lychee Emulator 的正式服环境运行，版本 12.1.7，构建 71586，Interface 120107，D3D11 WARP。使用[演示插件](../examples/LycheeGallery)和[输入脚本](../tools/gallery-input.mjs)创建真实插件对象。画面使用默认黑红主题，示例传入内容、尺寸、位置、语义状态、预设与可选方向。Logo 属于演示插件。切换外部场景仍保留深色窗口。

在库根目录执行下列命令，完成后打开 `dist/visuals/emulator-20105/index.html`。索引可按组件名、页面、状态和环境定位原尺寸 PNG。`coverage.json` 记录所有入口。各目录的 `frames.json` 记录每个画面的描述、组件和 SHA-256。需要已安装的 Lychee Dev Toolkit 及模拟器资源，运行时不需要这些工具。

```sh
lycheedev emulate inspect --kind doctor
node tools/gallery.mjs all all
node tools/gallery-probes.mjs
node tools/gallery-index.mjs
```

The harness stages the full sample addon in a temporary folder. It uses actual Lychee Emulator input and rendering. The offline HTML index opens the resulting PNGs. A clean checkout generates them on demand. Use `node tools/gallery.mjs all all charts timers` to repeat a subset after the first full pass. Regenerate the index after changing a capture.

## 检查范围 · Scope

| 目录 | 语言 | 画面 | 缩放 | 场景 |
| --- | --- | --- | --- | --- |
| `zhCN` | 中文 | 1280 × 880 | 1 | 深色外景 |
| `enUS` | English | 1600 × 1100 | 1.25 | 明亮外景 |
| `small` | 中文 | 1024 × 704 | 0.8 | 明亮外景 |

每种环境 14 个默认页面及 54 个操作状态，共 204 帧。逐页查看了三种环境的默认组件，另看弹窗、输入、选择、计时、动效、复用和改动后的关键画面。脚本校验输入结果和图像文件，人工检查文字、边缘、对齐、层级和状态差异。204 是捕获数，未把同一页面的每次输入重复计作独立组件。

The public catalog contains 138 entries. 99 produce or directly affect a visible result, including shared aliases and layout effects. The other 39 are helpers such as property queries, text measurement and disposal. They are exercised through their callers and Lua tests. `Snap` affects the placed layout, `Group` coordinates descendant feedback and `Draggable` moves a window. These do not have independent pixels. Names below are assigned once to their clearest example. Parentheses select the corresponding input state.

| 演示页 · Page | 数量 | 入口与代表状态 · Entry and state |
| --- | ---: | --- |
| `controls` 按钮与选择 | 15 | `Button` (pressed) · `Check` (changed) · `Checkbox` (changed) · `ChoiceTrigger` · `Draggable` (drag) · `Group` (focused) · `IconButton` · `IconToggle` · `Navigation` (changed) · `Panel` · `Segmented` (press) · `Selection` (changed) · `Shadow` · `Text` · `ToggleButton` |
| `forms` 输入与表单 | 11 | `ChipGroup` · `Choice` (choice) · `Edit` (focus) · `Field` · `FormRow` · `Number` · `NumberStepper` · `SearchBox` · `Slider` · `SwatchGroup` · `ValidatedInput` (error) |
| `charts` 数值与趋势 | 11 | `ColumnChart` · `Delta` · `Heatmap` · `Meter` · `ProgressBar` · `ProgressRing` · `RangePlot` · `SegmentedBar` · `StackedBar` · `Stat` · `Timeline` |
| `media` 图标与媒体 | 11 | `ActionSlot` · `Avatar` · `CheckMark` · `GameIcon` · `Glyph` · `Icon` · `IconSlot` · `IconStrip` · `Image` · `Sprite` · `StatusDot` |
| `lists` 列表与表格 | 8 | `Columns` · `DataTable` (rebound) · `Header` · `List` · `Pagination` (rebound) · `ScrollBar` (rebound) · `TableHeader` (rebound) · `VirtualList` (press) |
| `browse` 浏览与检索 | 3 | `CommandPalette` (search) · `Tree` (search) · `VirtualGrid` (search) |
| `feedback` 消息与反馈 | 7 | `Disclosure` · `EmptyState` · `LogView` · `Notice` · `Skeleton` · `StateView` (success) · `Tabs` (success) |
| `overlays` 弹窗与浮层 | 7 | `ConfirmDialog` (confirm) · `Modal` (modal) · `NotificationQueue` (notification) · `Popover` (popover) · `RadialLayout` (popover) · `Snap` (popover) · `Tooltip` (tooltip) |
| `settings` 设置与排序 | 7 | `ColorPicker` (wheel) · `ColorWheel` (wheel) · `GradientPicker` (wheel) · `IconPicker` (icons) · `KeyRecorder` (changed) · `MultiSelect` (multi) · `ReorderList` (changed) |
| `layout` 布局与原生控件 | 9 | `Box` · `Column` · `Container` (resize) · `Fill` · `NativeButton` (resize) · `NativeFrame` · `NativeInput` · `Row` · `Surface` |
| `timers` 倒计时 | 5 | `CooldownOverlay` · `TimerBar` · `TimerIcon` · `TimerRing` · `TimerStack` (pause) |
| `events` 事件时间轴 | 1 | `EventTimeline` (progress) |
| `glow` 轮廓与发光 | 1 | `Glow` (phase1) |
| `badges` 徽章 | 3 | `Badge` · `BadgeGroup` (wrap) · `Tag` |

## 复核结果 · Observations

[输入框专项回放](input-events.md)记录了程序回填、延迟事件、键盘输入、清空与释放。[画廊逐像素对照](experiments/20105/input-gallery.json)按相同语言、缩放、帧和交互匹配 20104 与 20105 的 204 张原尺寸截图。变化都在右上角的版本号内，拖窗状态按实际拖动距离计算位置。保留两版的画廊目录后，用 `node docs/experiments/input-gallery.mjs` 复查。

All 204 current gallery frames matched the previous build outside the version label, including the moved window. The [input replay](input-events.md) also checks state before a delayed event can arrive.

| 页面 | 走过的操作和修复后的表现 |
| --- | --- |
| `controls` | 悬停、按住、禁用、选中再按、复选、拖窗、重开。普通按钮选中无点，导航保留短条。分段当前项使用独立选中色，修改搜索高亮不影响它。常规按钮悬停底与主底共用胶囊轮廓。 |
| `forms` | 聚焦、错误提示、改步进值、选菜单、选色样。长文字保留内边距。修复分数缩放时输入底和聚焦边的接缝。 |
| `charts` | 零值、部分、满值、分段、反向、局部更新。`probes/rings.png` 另对比五种直径和两种端帽。圆头在 99% 仍有缝，100% 闭合。 |
| `media` | 图标与角色换绑、取消缺位、数量、去色、横排纵排与溢出。灰度只作用于指定格，绑定新项目时清理旧角标。 |
| `lists`、`browse` | 选中、按住换行、滚动、排序、翻页、展开、输入检索与执行。双行左标记高 30，距正文 11，切换不挤动文字。 |
| `feedback`、`overlays` | 重试、切页、折叠、关闭消息、确认与取消、悬停说明、弹出环形操作、通知队列。检查了焦点、遮罩和弹层前后关系。 |
| `settings` | 拖动取色盘、亮度与不透明度、通道模式、渐变端点、搜索多选、图标选择、按键录入与重排。色盘与数值共用颜色状态。 |
| `layout` | 缩放容器、重新分配宽度、原生按钮和输入。适配后原始事件仍可用。 |
| `timers`、`events` | 对比初始、推进、暂停、校时、到期、停止和重启。相同时间的标记分到不同通道，横轴、纵轴、反向、独立环与栈使用同一模型。 |
| `glow` | 柔光、追光、绽放各取不同时刻，停用、单次触发、重播、切换场景。对比方形、圆形、胶囊与长条。没有异形图案或白底。 |
| `badges` | 查看柔和、实色、描边和八种色调，点击已读和恢复，调整宽度再换绑。0 可自动隐藏，超限显示 99+，条目换行后能恢复。 |

本次只在模拟器中实渲染正式服环境。其他产品线只做清单和离线能力测试。游戏内战斗保护、受限值、其他插件叠加、输入法、真实 GPU 开销与帧率仍需对应客户端验证。计量结果见[本版性能报告](input-events.md)。

Rendered here on the retail emulator only. Other products received source and capability checks. Verify combat restrictions, restricted data, other addons, IME behavior, actual GPU use and frame time in the target game client.

## 第三方接入和换肤 · Consumer and skin tests

`node docs/experiments/starter.mjs` 从空目录生成模板，在 660 × 380 的中英文环境下分别运行内嵌、独立依赖与三种构建包。[70 张截图的哈希](experiments/20105/starter.json)按语言分组逐项校验。用 `node docs/experiments/skin-coverage.mjs` 复查 [14 页的材质切换](experiments/20105/skin-coverage.json)，再用 `node docs/experiments/studio.mjs` 复核 [780 × 490 的四种材质包](experiments/20105/studio.json)。这些工具创建临时目录，在后台启动独立会话，结束后清理。实验图片在主索引同级的 `starter/`、`materials/`、`studio/`。

The starter tests check embedded, dependency and three packaged modes in two locales. Material tests cover the gallery and a third-party consumer. Use the scripts above with the [requirements](materials.md). Test captures live in the three folders next to the gallery index.

`node docs/experiments/consumer.mjs` 用 MoonWatch 回放独立开发者的接入步骤。对比源码和三种解压包的九个状态，检查切换主题、换材质、关闭重开和完整复位。查看[36 张画面的哈希与运行读值](experiments/20105/consumer.json)。

The MoonWatch replay compares the original addon and all three packaged modes. Every reset must restore the original pixels and token values. See the [independent consumer report](compiler-audit.md).
