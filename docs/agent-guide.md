# Agent 使用 LycheeUI 的工作规范

**中文** · [English](agent-guide.en.md)　|　[开发者首页](../README.md) · [目录与画面](emulator.md) · [编译器](compiler.md) · [签名与选项](api-index.md)

适用于 **LycheeUI 2.0.1，加载序号 20105**。先看[场景与接口](v21.md)和[迁移手册](v2.md)。[路线图](upgrade-plan.md)中没有对应代码的名字仍是规划。

## 从空目录到可点击的插件

在**完整源库根目录**或 `LycheeUI-2.0.1-sdk.zip` 解压出的 `LycheeUI-SDK/` 目录执行。脚本需要 Node 24.2+，检查与打包另需 Lua 5.1。目标目录必须是新的，已有插件直接沿用原入口。玩家只需游戏和插件文件。无需编译即可运行。

**编译前先确认**当前目录有 `tools/build.mjs` 和 `tools/compiler.lua`。仅有运行包或 Agent 技能包时，使用同版本 SDK。分别看 `compiled` 和 `materials.compiled` 判断样式、材质是否生成。详见[编译器示例与结果检查](compiler.md)。

```powershell
$Starter = "skills/lycheeui-addon/scripts/new-addon.mjs"
node $Starter ../TrailKit --library . --interface 120107
node tools/agent.mts check ../TrailKit --strict
```

把生成的 `TrailKit` 目录放入目标客户端的 `Interface/AddOns`。登录输入 `/trailkit`，点击“标记就绪”，徽章变成“已就绪”。再点击“切换配色”，选中按钮变绿。关闭后重开，状态保留。撤销并切回原配色，画面恢复。没有开发工具时，照[手工目录与完整 Main.lua](../README.md#在自己的插件中使用)接入。

1. **直接嵌入**。上面的命令生成 `TrailKit/TrailKit.toc`、`Main.lua` 和 `Libs/LycheeUI/{embeds.xml,Runtime,Media,LICENSE}`。TOC 先列 `Libs\LycheeUI\embeds.xml`，再列 `Main.lua`。从 `ns.LycheeUI` 取引擎。
2. **独立依赖**。另选空目录，运行 `node $Starter ../linked/TrailKit --standalone --interface 120107`。同级安装完整的 `LycheeUI/LycheeUI.toc`。宿主 TOC 写 `## Dependencies: LycheeUI` 和 `Main.lua`。读取 `_G.LycheeUI2` 并传 `media=L.media`。不要同时再加载内嵌副本。
3. **可选打包**。下面三条构建命令分别产出完整的内嵌包。静态样式在库后、宿主前加载。动态类名继续在 Lua 中处理。只安装其中一个。检查压缩包里只有一层 `TrailKit/`。

**分发许可**。使用[完整套件](../README.md#下载)时，嵌入库会保留 [MIT 许可证](../LICENSE)，独立依赖模板会附上 `LICENSE-LycheeUI.txt`。保留这些文件和宿主自己的许可证。若使用首发 ZIP，请手动补上许可文件。

```powershell
node tools/build.mjs ../TrailKit --mode dynamic --strict --out dist/TrailKit-dev.zip
node tools/build.mjs ../TrailKit --mode auto --strict --out dist/TrailKit.zip
node tools/build.mjs ../TrailKit --mode static --strict --out dist/TrailKit-static.zip
node tools/agent.mts materials Button
node tools/agent.mts skin examples/StudioKit
```

**插件作者**维护 `Main.lua`、TOC、翻译、私有图片与可选的 `Materials.lua`、`lycheeui.json`。保留宿主的存档、权限与生命周期。**库维护者**在源库修改 `Runtime/`、`Assets/`、`tools/` 和测试。`Runtime/Generated/`、成品里的 `Generated/`、`.lock` 与 ZIP 由工具生成。升级整体替换嵌入库。见[技能入口](../skills/lycheeui-addon/SKILL.md)、[完整模板](../skills/lycheeui-addon/assets/Main.lua)、[材质示例](../examples/StudioKit/Main.lua)和[自动交互验收](experiments/starter.mjs)。

### 参数、返回值和事件速查

下面使用完整参数名。`parent` 是调用方的原生容器，`options` 可省略。先查 `component` 和 `options`，细节以 [API](../API.md) 及相应组件源码为准。调用方负责设置根对象锚点。

| 构造 | 默认和返回 | 事件或更新 |
| --- | --- | --- |
| `C.Button(parent,text,width,action,options)` | 原生 Button。默认 `buttonWidth`、`buttonHeight` | `action(button,…)`，调用 `:SetActive(bool)`、`:SetAvailable(bool)`。选中点需显式开启 |
| `C.Check(parent,label,onChange)` | 关闭的开关 Button | 用户操作调用 `onChange(bool)`。`:SetValue(bool,animate)` 静默更新 |
| `C.Edit(parent,width,height,multiline,search,variant)` | 输入外壳，默认单行且不抢焦点 | 回填用 `field:SetValue(text)`。原生 `OnTextChanged` 的时序因客户端而异，见[输入事件](input-events.md) |
| `C.Tag(parent,text,options)` | 与 Badge 同一工厂。文字 neutral/soft，数字 brand/solid，上限 99 | 展示用 Frame，`:SetText`、`:SetCount`、`:SetTone`。筛选交互用 ChipGroup |
| `C.VirtualList(parent,width,height,rowHeight,onSelect,onHover,options)` | 默认 `listRowHeight`、回收可见行 | `:SetItems(keys,render)`，用 `render(row,key)` 覆写完整内容。`:Select(key,true)` 静默同步 |
| `C.ProgressBar(parent,options)` | Frame，默认取值 0 到 1 | `:SetValue(n)`、`:SetTexture(source)`。按时间推进用 [TimerBar](timers.md) |

**热更新**。`liveColors=true` 适合只换色。`liveTokens=true` 包含换色，并支持 `ui:SetTokens({buttonRadius=9,controlGap=12})`。固定数值保持固定。原生几何用 `ui:BindTokens`，结束时 `:UnbindTokens`。`materials={}` 须在创建控件之前开启。用 `ui:SetMaterial(button,"surface",source,"hover")` 指定状态，同位置传 `nil` 还原。[八类参数](tokens.md)与[材质目录](materials.md)列出支持范围和限制。

**排错顺序**。引擎为空先查 TOC 与命名空间。图片空白查 `media`、FileID、TGA 尺寸和大小写。`unbound material host` 先确认开关和真正持有插槽的子控件。样式不生效用 `inspect … --target Button --addon ../TrailKit`，检查该状态、类名覆盖和运行库版本。布局不刷新先确认没有固定数字或外部锚点占用，再检查绑定。`ui:Hide()` 和 `:Resume()` 只用于整个 Context 的可见性，同一个面板隐藏时保留其他页面的工作。只对声明有 `:Release()` 的对象调用该方法。

## 1. 先查正在使用的副本

1. 读消费插件的 TOC、库目录、`embeds.xml`、[`Runtime/Core/Core.lua`](../Runtime/Core/Core.lua) 中的版本和已有 UI 封装，确认目标客户端、语言和素材路径。查当前仓库[嵌入方式](../README.md#在自己的插件中使用)、[组件契约](../API.md#components)和[设计规范](../DESIGN.md)。多个插件可能各带一份库，不依赖其他插件帮忙升级。
2. 沿用已有的 Context、翻译表、主题、状态和窗口入口。先检索库工厂和产品已有组件，再决定是否做组合。未提供的组件可由已有组件拼成，跨产品可复用的缺口单独记录。
3. 消费方只维护业务、数据、页面和产品资源。共享库变更从独立源库开始，经验证后同步完整版本。遵守[运行文件冻结范围](../.lock)，避免手改某个产品内嵌副本。

### 用工具确定签名和边界

在源库根目录使用 Node 24.2+ 和 Lua 5.1。`LUA51` 可指向解释器。查消费插件私有类时传入其源码根目录。

```sh
node tools/agent.mts components
node tools/agent.mts api ui:Set
node tools/agent.mts component Button
node tools/agent.mts options Badge t
node tools/agent.mts token selectedHover
node tools/agent.mts tokens brand
node tools/agent.mts utilities
node tools/agent.mts states
node tools/agent.mts icons mono-
node tools/agent.mts complete "selected:hover:bg-" --target Button
node tools/agent.mts inspect "bg-card hover:bg-field" --target Button --addon examples/LycheeDemo
node tools/agent.mts check examples/LycheeDemo --strict
node tools/agent.mts snippets --out dist/lycheeui.code-snippets --addon examples/LycheeDemo
```

`catalog` 输出完整 JSON。`component` 给出签名和文件，`options` 查选项。`complete` 返回前缀建议和可解析的颜色。VS Code 可导入生成的代码片段。给 `--target` 时只对已声明的槽做静态核验，动态注册与运行时才知道的目标必须实际创建验证。`invalid` 是无效样式，`hot` 指可能在逐帧回调里构造或解析，`conflict` 是同层覆盖，`dynamic` 交给运行时。严格模式把冲突当错误。名称和别名间接调用可能漏报，检查结果不代替运行测试。

## 2. 按任务选入口

**客户端差异走 [Client Gate](v21.md#客户端隔离)。** 先检查 `ui.Client:Has(...)`，新增能力集中在 [ClientGate.lua](../Runtime/Core/ClientGate.lua)。正式服 12.1.7 的 TOC 编号是 `120107`。游戏更新时同步核对开发 TOC、消费方示例、接口目录和隔离测试。逐个验证目标接口，记录哪些只通过了静态检查。

| 要做什么 | 现有入口和注意事项 |
| --- | --- |
| 普通底、圆角、悬浮层 | 纯色 `C.Fill`，圆角 `C.Panel`，交互表面 `C.Surface`，浮窗 `C.Shadow`。面板底色不裁切子对象 |
| 文本和图标 | `C.Text`、`C.SetTextStyle`、`C.Glyph`、`C.Icon`、`C.GameIcon`。Glyph 只传已打包的名称。完整 UV 用 Icon，游戏图标用 `ctx:SetGameTexture` 或 `ctx:SetGameAtlas` |
| 选择和操作 | `C.Button`、`C.IconButton`、`C.Check` 开关、`C.Checkbox` 复选、`C.Segmented` 少量互斥选项、`C.Choice` 较多选项、`C.Navigation` 导航 |
| 输入和反馈 | `C.Edit`、`C.Number`、`C.Slider`、`C.Notice`、`C.Modal`、`C.Tooltip`、`ctx:OpenMenu`。`C.Field` 只提供外壳，输入用 Edit。Number 回调得到文本 |
| 排列和长列表 | `C.Row`、`C.Column`、`C.Box`、`C.Container`、`C.List`、`C.TableHeader`。固定行高优先，确有长内容再用变高测量 |
| 借用已有原生对象 | `C.NativeFrame`、`C.NativeInput`、`C.NativeButton`。保存租约，失去归属后停止写入，结束时归还 |
| 进度与序列 | 普通可计算数值用 `C.ProgressBar`、`C.ProgressRing`、`C.SegmentedBar` 或 `C.StackedBar`。受限值保留在客户端明确允许的原生路径。 |
| 图标与图集 | 用 `ctx:GetSpriteInfo(name)` 查询当前插件可用的切片，内置图标见[图集目录](../Runtime/Generated/AtlasData.lua)。默认用 `C.Sprite`，同槽切图用 `:SetSprite`，可染色符号加 `mono-`。游戏贴图仍走 `C.GameIcon`。 |
| 表单与反馈 | `C.SearchBox` 用 `:SetValue(text)` 静默回填，点击清空时只通知一次。无需手动刷新清空按钮。另有 `C.NumberStepper`、`C.IconToggle`、`C.ToggleButton`、`C.Badge`、`C.Stat`、`C.EmptyState`、`C.IconStrip`、`C.IconSlot`。 |
| 大量数据 | 等高网格用 `C.VirtualGrid`，列宽联动用 `C.DataTable`，展开分组用 `C.Tree`，命令检索用 `C.CommandPalette`，限长记录用 `C.LogView` |
| 设置和编辑 | `C.Tabs`、`C.Disclosure`、`C.Pagination`、`C.FormRow`、`C.ValidatedInput`、`C.ChipGroup`、`C.SwatchGroup` |
| 预览和反馈 | `C.Image`、`C.Avatar`、`C.ActionSlot`、`C.StatusDot`、`C.Skeleton`、`C.StateView`、`C.ConfirmDialog` |
| 数值变化 | `C.Delta`、`C.Meter`、`C.ColumnChart`、`C.RangePlot`、`C.Heatmap`、`C.Timeline` |
| 状态和计数 | `C.Badge` 与 `C.Tag` 共用实现，`C.BadgeGroup` 批量排版。需要交互用 `C.ChipGroup`，见[徽章](badges.md) |
| 计时 | `ctx:CreateTimerSet()` 共享数据，`C.TimerBar`、`C.TimerIcon`、`C.TimerRing`、`C.TimerStack`、`C.EventTimeline`、`C.CooldownOverlay` 共享时间，见[计时](timers.md) |
| 动效和图层 | `C.Glow`、`C.ActionSlot`、`C.IconStrip`、`C.Meter`、`C.SegmentedBar`，见[发光](glow.md)、[图层](layers.md) |
| 设置与浮层 | `C.ColorPicker`、`C.ColorWheel`、`C.GradientPicker`、`C.KeyRecorder`、`C.ReorderList`、`C.Popover` 等，见[设置](settings.md) |

**先确定数据的更新频率。** 构造时创建子控件。虚拟格子的 `initialize` 创建一次，`render` 可反复执行，`recycle` 断开数据和临时引用。单项变化走 `RefreshItem`，固定列表的纯内容变化走 `PatchContent`。搜索过滤和树形展开会扫描数据，调用者按数据规模决定何时提交新查询。日志成批写入走 `AppendBatch`。见[组合示例](../examples/workbench.lua)。

**验收性能时分开记录四件事。** 报告加载后常驻 KiB、热路径耗时和临时分配、回收后保留量、预热后新增原生对象数。运行 `lua tests/scenarios.lua` 和 `lua docs/experiments/scenarios.lua`。对比版本用相同机器、同一脚本、独立进程。进游戏再看帧耗、滚动点击、遮罩、输入法和战斗内限制。

**先分清图片由谁提供。** 库提供裁切、圆角、布局、交互反馈和可跨插件复用的操作与职责符号。品牌 Logo 使用产品原图。具体副本背景、装备插画、活动横幅和演示配图留在各自插件或示例中。需要切片时，在构建窗口前用 [`ctx:RegisterAtlas`](v2.md#插件自己的图集) 注册一次。不要把产品资源写入共享 Media、内置索引或组件默认参数。

**图标默认保持原色。** 空缺、不可用和未选中分别由数据、交互和选择状态决定。职责缺人只改 `IconStrip:SetItems(names,styles)` 对应位置的去色和透明度，补位清掉该格样式。不要把灰色写进源贴图，或为了灰显某个槽把整行禁用。[使用示例](v2.md#一个可运行的组合)展示了补位和移除时的更新。

查字段用 `LycheeUI:GetThemeField(key, defaults)`，查槽用 `GetStyleSchema` 和 `GetElementSchema`。不确定的方法先查对应版本源码或 [API](../API.md)，不要猜。工厂用点，实例方法用冒号。

**交付前检查实际包。** 在源库根目录运行 `node tests/verify_snapshot.mjs`。将解压后的 LycheeUI 目录作为最后一个参数，再分别运行该脚本、`lua tests/consumer_atlas.lua`、`lua tests/client_capabilities.lua`、`lua tests/style_runtime.lua` 和 `lua tests/scenarios.lua`。验证旧版共存时用 `lua tests/embedded_upgrade.lua <旧目录> <新目录>`。

## 3. 一次构建，反复更新

以下两个片段合起来就是[可运行示例](../examples/teams.lua)，TOC 先加载库。示例只展示公开的本地数据。已经有窗口的插件复用原窗口和 Context。

```lua
local addon, ns = ...
local LycheeUI = assert(ns.LycheeUI)
assert(LycheeUI.version >= 20105)
local window = CreateFrame("Frame", nil, UIParent)
window:SetSize(380, 240)
window:SetPoint("CENTER")
window:Hide()

local ctx = LycheeUI:CreateContext({
    addon = addon,
    parent = window,
    themeDefaults = {contentInset=16, actionWidth=96},
})
ctx:SetWindow(window)
local C, T = ctx.C, ctx.Theme
C.Panel(window, "panel", "panelRadius")
local title = C.Text(window, "队伍", "titleFontSize", "text")
title:SetPoint("TOPLEFT", T.contentInset, -T.contentInset)

local close = C.Button(window, "关闭", T.actionWidth, function()
    window:Hide()
end, {variant="compact"})
close:SetPoint("TOPRIGHT", -T.contentInset, -T.contentInset)
window:HookScript("OnHide", function() ctx:Hide() end)
```

```lua
local list = C.List(window, window:GetWidth()-2*T.contentInset,
                    160, T.listRowHeight)
list:SetPoint("BOTTOMLEFT", T.contentInset, T.contentInset)
local data = {}
local function render(row, key)
    local item = data[key]
    ctx:SetText(row.title, item.name)
    ctx:SetText(row.meta, item.note or "")
end
function ns.ShowTeams(keys, records, changedKeys)
    data = records
    if not window:IsShown() then
        ctx:Resume()
        list:SetItems(keys, render)
        window:Show()
    else
        list:SetItems(keys, render, changedKeys)
    end
end
function ns.HideTeams()
    window:Hide()
end
```

- 示例里的中文和样例窗口尺寸属于页面。正式接入替换为产品翻译和页面配置。关闭按钮可直接隐藏窗口，`ctx:Hide()` 仅清理库工作。重新显示前调用 `ctx:Resume()`。不在每次刷新时新建 Context。
- 使用稳定业务键，行号只表示位置。`changedKeys` 是集合，例如 `{[42]=true}`。首次展示、数据来源不明或需全面刷新时省略。使用 SetItems 时，固定行高、相同 render、无 `rowElementKey` 才走增量。未升级的副本沿用普通刷新。具体见[列表契约](../API.md)。
- 数据顺序、行高、选择和行身份都稳定时，先更新数据源，再用 `list:PatchContent(changedKeys, paint)`。只写变化的内容，不重绑、不操作布局、不关闭弹层。空集直接跳过。滚动、结构或回调归属改变时仍用完整路径。
- 行扩展区在构造的 `initializeRow` 或 `SetRowInitializer` 中创建。每次换绑都写齐两种状态，清空旧图标、提示、选中、禁用和倒计时。处理回调时读取当前键。自管元素换绑用 `C.RekeyElement` 和 `C.ApplyElement`。
- 列表暂时清空用 `Clear`，终止使用才用 `Release`。布局、元素、样式与原生租约用各自的释放接口。隐藏窗口还要停止产品自己注册的事件、计时和数据订阅。

## 4. 样式和性能

1. **先选角色。** 正文、次要文字、强调、危险、选中分别有语义。新增产品 token 放 `themeDefaults`，启动覆盖放 `theme`。颜色用 0 到 1 的 RGB 或 RGBA。不要修改共享数组。频繁换色时构造传 `liveColors=true`，用 `ctx:SetColors` 和 `ctx:ResetColors`。结构和字体分别走布局与 `ctx:SetFont`。图标遮罩是离散档，精确取值见[手册](v2.md)。
2. **按槽覆盖。** 配方控制同类组件，元素 ID 标识稳定部件，业务键区分重复实例。工具类在启动时声明，先确认目标槽存在。检查[状态次序与绑定](styles.md)。固定样式覆盖的属性不再用事件回调反复抢写。Row、Column 或 Box 持有的宽高与锚点交给布局处理。
3. **按需更新。** 事件到来先区分内容、颜色、几何。普通值相同时跳过重复写入。颜色改变不触发布局。列表滚动和战斗高频路径不解析类名、不重建目录、不反复创建控件。动画用已有 Motion，支持减少动画。仅在确实需要时运行更新任务，并提供停止路径。
4. **区分可计算和仅可显示的数据。** 受限战斗数据不走通用格式化、比较、排序、阈值推断、日志或普通进度运算。使用目标客户端明确允许的原生展示路径。保留未知态。战斗中不对受保护对象做受限改动，延后的布局先重新确认归属。依据见[暴雪说明](https://worldofwarcraft.blizzard.com/en-us/news/24246290/combat-philosophy-and-addon-disarmament-in-midnight)。

### 荔枝默认外观

1. **先看产品是否已有主题。** 新版默认是[近黑荔枝](upgrade-plan.md#荔枝深色的基准)。用 `LycheeUI:GetUtilityCatalog()` 查工具类族，构造时传 `classes` 或调用 `C.Classes`。变色只需改主题或状态，不在悬停、拖动、滚动和计时回调中拼类名。新增组件通过 `ctx:RegisterComponent` 仅注册在自己的 Context。
2. **共用背景。** 根窗口画一次底，顶栏、内容区、底栏和纯布局节点默认不再加底。默认 `surface` 和 `surfaceContainer` 共用近黑色。独立操作区用 `surfaceLow`，单独的输入控件用 `surfaceHigh`，列表选中用 `selected`。不要在每个子面板写颜色常量。
3. **不画文字下划线。** 普通按钮默认无红点，页签用选中底和字色，单选行用左侧标记，多选用勾。文字按钮、链接、悬停态和键盘焦点都不加底线。支持焦点的控件保留整圈轮廓。输入状态由控件统一处理，用 SetActive、SetAvailable、SetValue 改状态。不要在业务 OnEnter 或 OnLeave 里直接重涂整个按钮。切换主题后检查已选项仍有形状提示，职业、品质和战斗状态保持各自含义。

### 对高频组件的额外要求

写之前列出触发事件、最大可见个数、变化频率、数据是否受限、何时停用。区分首次出现、同值重复、单字段变化、完整重绑和关闭五条路径。每次变更都拿等量数据对照。先量 render 次数、原生读写、首次与预热后的对象增量，再看分配和客户端帧耗。不要把整个 UI 树放进 `OnUpdate`，不要以常驻大缓存换取好看的热路径数字。离线[设计实验](experiments/dispatch.lua)只可在独立进程运行，不能被 TOC 或产品示例加载。

### 控制每次更新的成本

1. 能确定行键、行高、状态和顺序都不变时用 `list:PatchKey(key, paint)`。图表只改一段用 `:PatchSamples(values, first, last)`。徽章组只变一项用 `:SetItem(i, item)`。大量计时更新用 `set:Batch(fn)`。
2. 同一帧只关心最后值时用 `ctx:QueueUpdate(key, fn, a, b, c)`，不同业务使用不同键。点击、日志、交易等逐个事件不要合并。
3. 发光持续开关用 `Stop` 和 `Play`。常态不建逐帧脚本，停用调用 `Release`。所有资源归属、清理与可访问性由创建方落实。[性能报告](compiler-audit.md)给出复测路径。

## 5. 提交前按改动验收

对照解压出的 SDK 和 Skill 时运行 `node tools/release.mjs --preflight --installed-skill ../lycheeui-addon`。维护库时，交付前先运行 `node tools/release.mjs --all`，再用 `node tools/release.mjs --check` 验证四份 ZIP。详见[交付验证](compiler.md#交付前验证--preflight)。

```sh
npm ci --prefix tools
npm --prefix tools run typecheck
node tools/test.mjs
node Assets/build.mjs --check
node Assets/verify.mjs
node tools/build.mjs examples/LycheeDemo --mode static --strict
node tools/build.mjs examples/LycheeGallery --strict
node tests/verify_snapshot.mjs
node tools/release.mjs
```

消费方只需运行自己的测试及打包检查。改库时在 `Runtime` 改源码，`embeds.xml` 决定加载顺序。`Assets` 生成 `Media` 和 `Runtime/Generated`，素材依赖见[构建说明](../Assets/build.mjs)。`tools`、`tests`、`examples`、`docs`、`dist` 分别存开发工具、测试、消费样例、文档和本地输出。不要手改生成表或锁文件。冻结校验会拒绝未记录的运行库变化。只有明确要更新本地冻结包时才在测试后执行 `node tools/release.mjs --freeze`，再复核最后两条。准备正式版本时可在首次冻结命令中加 `--tag v2.0.1`，标签必须与公开版本相符。该选项仅记录清单，不会执行 Git 操作。已标记的版本不可原地重冻。

- **外观**　实际尺寸检查正常、悬停、按下、选中、焦点、禁用、空值、长中文和长英文。至少覆盖当前用户缩放与一个分数缩放。调圆角时一起看焦点层、图标裁边和选中底。
- **交互**　走通主任务。清空搜索、滚动换绑、按下后换行、隐藏重开、拖动中关闭、取消弹层和程序赋值都要保持数据正确。检查菜单、焦点和回调归属。
- **回归**　消费方先跑自己的测试。库改动按[离线命令](../README.md#仓库与验证)跑通相关合同。外观和战斗限制以目标客户端验证。测性能时固定输入、记录热身和对象增量，区分累计分配与常驻内存。
- **交付**　说明消费方与库版本、复用了哪些组件、改了哪些产品配置、哪些客户端实际验证、还缺什么验证。新增通用组件时补签名、槽与状态、输入契约、更新和释放、素材、降级、可运行示例与回归测试。

### 可给 Agent 的任务模板

> 在指定消费插件里完成【页面和交互】。先确认目标客户端与内嵌 LycheeUI 版本，读本指南和产品已有封装。按【视觉参考】组织信息，用【数据源和稳定键】更新，明确【哪些数据可能受限】。保持原有业务回调与偏好存储。验收【主任务、缩放、隐藏重开、性能场景】。交付变更位置、验证证据、缺失能力和降级。规划中的 API 须先查到当前副本的实现才能调用。
