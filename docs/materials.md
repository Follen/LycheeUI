# 全库材质 · Skinning and material compilation

[中文指南](agent-guide.md) · [English guide](agent-guide.en.md) · [八类参数 / Tokens](tokens.md) · [编译器 / Compiler](compiler.md) · [完整样例 / StudioKit](../examples/StudioKit)

用 `materials={}` 或 `liveMaterials=true` 创建需要换肤的 Context。普通窗口可省略，两者都不开时，库不创建全局皮肤订阅表。开启后新建的控件按类型绑定自己的绘制部位。已有的原生区域可以手动绑定。材质只处理外观。按钮状态、计时进度、图标内容和数据仍由原控件维护。

Use `materials={}` or `liveMaterials=true` before constructing widgets that need skins. A static Context skips the material registry. Bind an existing native texture explicitly. Materials affect paint. Widget state, progress, icon content and data remain under their original owners.

## 从一张图到多级覆盖 · A working example

```lua
local addon, ns = ...
local L = assert(ns.LycheeUI or _G.LycheeUI2)
local ui = L:CreateContext({
  addon=addon, media=not ns.LycheeUI and L.media or nil, liveTokens=true,
  materials={
    assets={cloth={file=130871,tint="primary"}, check={sprite="mono-confirm",tint=false}},
    defaults={surface=130871},
    Button={surface="@cloth",states={hover={surface=130871},["selected:hover"]={surface="@cloth"}}},
  },
})
local C=ui.C
local b=C.Button(UIParent,"Preview",152,function(self) self:SetActive(not self.active) end)
b:SetPoint("CENTER")
local bar=C.ProgressBar(UIParent,{width=180,height=10,value=.68})
bar:SetPoint("TOP",b,"BOTTOM",0,-14)
ui:SetMaterial(bar,"fill","@cloth")
ui:SetTokens({primary={.08,.64,.52,1}})
local path,tint,uv,name=ui:GetMaterial(bar,"fill")
assert(path==130871 and name=="cloth")
ui:SetMaterial(bar,"fill",nil)
ui:SetMaterials({Button={surface=false,states={hover=false}}})
ui:SetMaterials(false)
```

1. **继承**。从低到高是库默认、`defaults`、组件类型、实例。普通面板、图标、阴影还可继承 `Panel.surface`、`Image.icon`、`Shadow.shadow`。实例运行时覆盖优先于构造时的 `options.materials`。同一层按部位先查组合状态，再查选中加交互、焦点加交互、交互、标志组合、选中、焦点、常态。高层常态可以覆盖低层悬停。`checked` 等于 `selected`，`expanded` 等于 `focus`。`hover`、`pressed`、`disabled` 三者互斥。只有实际产生该状态的控件会自动切换。
2. **更新与还原**。`ui:SetMaterials(patch)` 合并组件和资源声明。类型、部位、状态或整个 `states` 传 `false` 移除该层。`ui:SetMaterials(false)` 清空主题级声明。`ui:SetMaterial(host,slot,src,state)` 改实例，`state` 可省略。在同一状态传 `nil` 清除运行时覆盖。`ui:ClearMaterials(host)` 清掉实例运行时覆盖并回到常态，适用于行复用。构造参数仍保留。`ui:UnbindMaterials(host)` 还原并拆除绑定。`ui:GetMaterial(host,slot)` 返回当前覆盖的路径或 FileID、颜色、UV 和逻辑名。没有覆盖或该部位尚未创建时无返回值。两个设置方法返回变更部位数。
3. **原生混用**。`ui:BindMaterials(frame,"Native",{surface=texture})` 返回 `frame`。按需用 `ui:SetMaterialState(frame,"selected:hover")` 驱动，`"rest"` 复位。原生贴图可恢复之前的图集、裁切和顶点色。原生纯色区域若无法回读原色，保留自己的还原逻辑。同一个部位归一个宿主与 Context 所有，换宿主前先解除绑定。不要同时让外部脚本向同一纹理写图。组合控件找对应子控件，不能对整张列表写行的插槽。
4. **资源**。可传 FileID、路径、`{file=path,uv={left,right,top,bottom}}`、`{sprite="mono-confirm"}`、`"@cloth"`。注册私有图集后再设置引用它的材质。`tint` 省略或为 `true` 跟随原部位的颜色，`false` 使用白色顶点保留原图色，也可给颜色 Token 或 0–1 的 RGB(A)。控件透明度仍生效。用 `ui:SetMaterials({assets={cloth={file=other,tint="primary"}}})` 热替换同名资源，保留专用格式与切片类别。普通图片可在整图与 UV 裁切之间直接切换。原始描述视为只读。
5. **快捷入口**。ProgressBar 与 Meter 的 `:SetTexture(source)` 和 `:SetTrackTexture(source)` 作用于填充与轨道。TimerBar、TimerStack 支持 `texture` 与 `trackTexture`。仅需一种材质时可在支持该字段的构造函数传 `materials`。列表行在重新绑定数据时要重新应用业务覆盖。

1. **Cascade**. Library default → `defaults` → kind → instance. A panel, icon or shadow can inherit `Panel.surface`, `Image.icon` or `Shadow.shadow`. Runtime instance overrides outrank construction options. Each layer resolves per slot in this order — full combination, selected+phase, focus+phase, phase, combined flags, selected, focus, rest. A higher rest rule can hide a lower hover rule. `checked` maps to `selected` and `expanded` to `focus`. Only one of `hover`, `pressed` and `disabled` is active. Automatic state changes require a corresponding widget event.
2. **Change or clear**. Merge with `ui:SetMaterials(patch)`. Pass `false` for a kind, slot, state or `states` to remove it. `ui:SetMaterials(false)` clears theme declarations. `ui:SetMaterial(host,slot,src,state)` sets a runtime instance override. Omit state for rest, or pass `nil` as the source for that same state to inherit again. Both setters return changed part counts. `ClearMaterials(host)` clears runtime instance rules and returns to rest while keeping construction options. `UnbindMaterials(host)` restores paint and detaches. `GetMaterial(host,slot)` returns file, color, UV and logical name or no values for uncreated or unskinned parts.
3. **Native**. `ui:BindMaterials(frame,"Native",{surface=texture})` returns the frame. Use `ui:SetMaterialState(frame,"selected:hover")` and `"rest"`. Atlas, crop and vertex color are restored. For unreadable native solids keep a host restore callback. Unbind before changing host or context. Give the texture a single writer. Target the actual child for a composed control.
4. **Sources**. Accept FileID, path, `{file=path,uv={left,right,top,bottom}}`, `{sprite="mono-confirm"}` or `"@cloth"`. Register a private atlas before referencing it. Omit `tint` or use `true` to follow the original color. Use `false` for original artwork, a token or normalized RGB(A) for explicit color. Host alpha still applies. Replace a named asset via `ui:SetMaterials({assets={cloth={file=other,tint="primary"}}})`. Preserve specialized formats and slice type. Ordinary images can freely switch between a crop and a full replacement. Treat descriptors as immutable.
5. **Convenience**. ProgressBar and Meter expose `:SetTexture(source)` and `:SetTrackTexture(source)`. TimerBar and TimerStack accept `texture` and `trackTexture`. Where supported, pass `materials` at construction. Reapply record-specific overrides in the virtual row renderer.

## 可替换部位 · Direct parts

`node tools/agent.mts materials Button`、`node tools/agent.mts materials` 和 `L:GetMaterialSchema()` 可查这张表。无括号表示普通图。表中包括内部绘制部件，并非每个名字都有同名构造函数。延迟创建的焦点、已选、边框、计时行或遮罩必须实际存在才有绘制结果。

Query the table with those commands. Unmarked slots accept regular images. These are renderer names, including internal parts. A focus layer, selection, border, timer row or mask must exist before it paints.

| 类型 / Kind | 部位 / Slots |
| --- | --- |
| ActionSlot | `back`, `edge`, `icon`, `mask` (mask) |
| Avatar | `back`, `icon`, `mask` (mask) |
| Badge | `surface` |
| Border | `border` (border), `edge` |
| Button | `hover`, `surface` |
| Check | `thumb`, `track` |
| Checkbox | `surface` |
| CheckMark | `stroke` |
| ChoiceTrigger | `hover`, `outline`, `surface` |
| ColorPicker | `mask` (mask) |
| ColorRamp | `controls` (controls), `rail` (rail) |
| ColorWheel | `cursor` (controls), `disk` (wheel) |
| ColumnChart | `fill` |
| CooldownOverlay | `mask` (mask), `tag` |
| Edit | `outline`, `surface` |
| EventTimeline | `stripe`, `track` |
| Field | `outline`, `surface` |
| Fill | `ink` |
| GameIcon | `mask` (mask) |
| Glow | `ant` (ant), `glow` (glow), `orbit` (orbit), `pixel` (pixel) |
| Glyph | `icon` |
| GradientPicker | `rail` (rail) |
| Heatmap | `fill` |
| IconButton | `hover`, `surface` |
| IconSlot | `icon`, `mask` (mask) |
| IconStrip | `icon` |
| Image | `icon`, `mask` (mask) |
| ListRow | `hover`, `mark`, `selected`, `surface` |
| Menu | `shadow` (shadow), `surface` |
| Meter | `absorb`, `fill`, `forecast`, `rail` (rail), `tick`, `track` |
| Modal | `shadow` (shadow), `surface` |
| Native | `surface` |
| Navigation | `hover`, `mark`, `surface` |
| Notice | `surface` |
| NumberStepper | `surface` |
| Panel | `surface` |
| Popover | `shadow` (shadow), `surface` |
| ProgressBar | `fill`, `rail` (rail), `track` |
| ProgressRing | `arc` (arc), `cap` (arc), `ringTrack` (arc) |
| RangePlot | `fill` |
| ScrollBar | `thumb` |
| Segmented | `surface` |
| SegmentedBar | `fill`, `rail` (rail) |
| Selection | `mark`, `surface` |
| Shadow | `shadow` (shadow) |
| Skeleton | `fill` |
| Slider | `fill`, `thumb`, `track` |
| StackedBar | `fill`, `rail` (rail) |
| StatusDot | `fill` |
| Surface | `surface` |
| Timeline | `fill` |
| TimerBar | `fill`, `track` |
| TimerIcon | `base`, `mask` (mask), `tag` |
| TimerRing | `arc` (arc), `cap` (arc), `ringTrack` (arc) |
| TimerStack | `fill`, `track` |
| Tooltip | `shadow` (shadow), `surface` |

## 组合与边界 · Composed controls and limits

| 入口 / Entry | 通过子部件配置 / Configure children |
| --- | --- |
| Tag, BadgeGroup | Badge |
| List, VirtualList | ListRow, ScrollBar, Selection |
| DataTable | ListRow, Button, ScrollBar |
| Tree, LogView | ListRow, ScrollBar |
| ReorderList | ListRow, Button |
| CommandPalette | Edit, ListRow |
| MultiSelect | ChoiceTrigger, ListRow |
| Choice | ChoiceTrigger, Menu |
| SearchBox | Edit, IconButton |
| Number, ValidatedInput | Edit |
| IconPicker | IconButton, Image |
| KeyRecorder, ToggleButton, ChipGroup, SwatchGroup, Disclosure, TableHeader | Button |
| NativeButton | Panel |
| NativeInput | Field |
| ConfirmDialog | Modal, Button |
| NotificationQueue | Notice |
| IconToggle, Pagination | IconButton |
| Tabs | Button, Selection |
| EmptyState | Glyph |
| StateView | Button, Glyph |
| VirtualGrid, NativeFrame | Native |
| Box | Panel, Border, Shadow |

- `Native` 需要主动绑定。`Icon`、`Sprite` 直接设置内容。文字、字体、布局、数据、事件没有独立材质。选项 `round` 或 `mask` 决定能否替换现有遮罩。`Panel` 只裁切自己的背景。没有遮罩能力时普通图退化为矩形。九宫格要求真正的面板部位，`slice={width,height,left,right,top,bottom}`，六个正整数且对边和小于源尺寸。不能再传 `uv`，过小尺寸会缩小边缘并隐藏空中心。九宫格圆角由源图提供。尺寸足够且客户端支持时，用单张原生切片。小尺寸或缺少能力时退回九片。
- `Native` requires explicit binding. Set `Icon` or `Sprite` content directly. Text, fonts, layouts, data and events have no material of their own. Mask replacement needs an existing mask, selected at construction with `round` or `mask`. Panels only clip their own background. Without masks regular images fall back to a rectangle. Nine-slice requires an actual panel and `slice={width,height,left,right,top,bottom}`, six positive integers with opposing margins smaller than the source. Omit UV. Small destinations compress edges and hide empty centers. Provide corners in the art. A native slice handles supported full-size destinations. Small or unsupported targets fall back to nine pieces.

| 专用格式 / Format | 模板 / Template | 尺寸 px |
| --- | --- | --- |
| rail | rails.tga | 512 × 256 |
| arc | arcs.tga | 1024 × 512 |
| border | borders.tga | 512 × 256 |
| shadow | shadow-*.tga | 128 × 128 |
| glow / orbit | glow.tga / glow-loop.tga | 1024 × 512 / 512 × 256 |
| ant / pixel | glow-ant.tga / glow-pixel.tga | 256 × 256 |
| wheel / controls | color-wheel.tga / color-controls.tga | 256 × 256 / 256 × 64 |
| mask | mask-*.tga | 方形透明度遮罩 / square alpha mask |

专用格式保持 [Media](../Media) 中同名模板的排布、透明区与帧顺序。它们保留渲染器的坐标，不接受自由裁切或任意异形发光。使用 `format="arc"` 等声明时须匹配部位。缺少本地文件会在构建时报错。外部 FileID 和其他插件的路径由宿主保证存在。对这些资源，错误路径没有自动内容替换。

Keep the layout, transparent padding and frame order of the corresponding [media templates](../Media). Specialized renderers own their sampling coordinates. Free cropping and arbitrary glow contours are unsupported. A declared `format` must match. Local missing files fail the build. Hosts must validate external paths and FileIDs. There is no automatic art substitution for invalid external paths.

## 构建 · Packaging

```sh
node tools/agent.mts skin examples/StudioKit
node tools/agent.mts check examples/StudioKit --strict
node tools/build.mjs examples/StudioKit --mode auto --strict
node docs/experiments/studio.mjs
```

最后一条是维护者的 Windows 对照实验，需要模拟器、ImageMagick、Lua 5.1 和 alien。接入时只用前几条。参照 [Materials.lua](../examples/StudioKit/Materials.lua) 在 TOC 的 Main.lua 前加载纯数据模块，格式为 `local _,ns=...` 和 `ns.Materials={…}`。在 [lycheeui.json](../examples/StudioKit/lycheeui.json) 写入如下配置。

The last command runs the maintainer comparison on Windows with the emulator, ImageMagick, Lua 5.1 and alien. For consumption load a data module before Main.lua. See [Materials.lua](../examples/StudioKit/Materials.lua) and [lycheeui.json](../examples/StudioKit/lycheeui.json).

```json
{"materials":{"source":"Materials.lua","atlas":true,"exclusiveDir":"Swatches"}}
```

1. `dynamic` 保留原脚本与图片。`auto` 在图集符合预算、状态达到 3 个或描述达到 8 项时预处理。`static` 处理可确定的字面表。混合业务代码、计算表达式和动态引用继续在 Lua 里执行。工具不执行宿主脚本。只在 ZIP 内池化相同描述、生成局部索引、切片比例、精灵编号和状态路由，保留逻辑名与 Token。
2. 仅处理声明的宿主私有 TGA。支持 24/32 位真彩，未压缩或 RLE，边长为 2 的幂且不超过 4096。`atlas=true` 时至多 128 × 128 的整图可打入一张至多 1024 × 1024 的图集，每边外扩两个像素。至少两张不同图片。`auto` 仅在图集像素数不超过独立图片的两倍时合并。未声明透明位的 32 位图、`pack=false`、`tile=true`、已有 UV、九宫格与专用格式保留独立文件。`tile` 是禁止合图的构建提示，实际平铺由宿主绘制。`exclusiveDir` 是宿主声明的专用目录。缺省不移除源图，发现其他路径或动态访问时保留。不要给共享目录加这个声明。
3. [四种模式](experiments/20104/studio.json)同尺寸比较各 8 个状态，包括悬停、按下、主题、局部覆盖、滚动复用、重开和复位。示例 9 张 32² 小图合并到 128² 后，按 RGBA 估算从 36 增至 64 KiB。该值不含独立卡片和游戏解码开销。详细见 [CPU 与内存](experiments/20104/studio.csv)。[整库部位记录](experiments/20104/skin-coverage.json)检查设置和还原时的绑定，不代表每种定制图片都经过人工美术验收。

1. `dynamic` keeps the source and art. `auto` preprocesses a qualifying atlas, three states or eight descriptors. `static` compiles eligible literal data. Mixed logic and dynamic expressions stay in Lua. Packaging never executes host scripts. The ZIP copy pools equal descriptions and stores private indices, normalized slice grids, sprite IDs and state routes. Names and token references survive.
2. Declared private TGAs use 24/32-bit truecolor raw or RLE, power-of-two dimensions up to 4096. With `atlas=true`, two or more different full images up to 128 × 128 can share one sheet up to 1024 × 1024, extruded by two pixels per edge. Auto limits sheet pixels to twice the originals. 32-bit images with undeclared alpha, `pack=false`, `tile=true`, UVs, slices and special formats stay separate. Tiling is a packing hint. Hosts implement tiled drawing. `exclusiveDir` declares a directory reserved for this data file. Omit it to keep sources. Other references or dynamic paths conservatively retain files. Keep shared folders out of this option.
3. [Four modes](experiments/20104/studio.json) cover eight matching-size states including hover, press, theme, per-instance changes, recycled rows, reopen and reset. Nine 32² images packed into 128² increase estimated RGBA bytes from 36 to 64 KiB, excluding the separate card and client overhead. See [CPU and memory](experiments/20104/studio.csv). The [slot sweep](experiments/20104/skin-coverage.json) checks binding and restoration. It does not visually certify every possible skin.
