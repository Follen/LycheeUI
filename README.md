# LycheeUI 2.0.1

**简体中文** · [English](README.en.md)　　[下载](#下载) · [插件开发者](#插件开发者) · [Agent](#agent) · [编译器](docs/compiler.md) · [API 索引](docs/api-index.md) · [MIT 许可证](LICENSE)

用 Lua 和《魔兽世界》的原生控件搭建插件界面。从一颗按钮到带筛选、图表和计时器的整页面板，都能共用一套颜色、间距、圆角和交互状态。每个插件用自己的主题、贴图和数据。

**2.0.1 修复了跨客户端的输入框同步。** 用 `search:SetValue(text)` 恢复搜索内容，清空按钮和占位文字立即更新，不触发筛选。用户输入或点击清空时，每次变化只通知一次。参见[升级说明与实测](docs/input-events.md)。

**[下载组件画廊](https://github.com/Follen/LycheeUI/releases/download/v2.0.1/LycheeGallery.zip)**，解压到当前客户端的 `Interface/AddOns/`，进入游戏后输入 `/lycheegallery charts`。画廊自带运行库，14 页示例可以直接操作。

![LycheeGallery 中的进度环、预测条、柱状图与区间图](docs/screenshots/zhCN-charts.png)

<details>
<summary>查看更多模拟器截图 · 取色盘、快捷键与发光效果</summary>

| 取色与设置 · `/lycheegallery settings` | 轮廓与发光 · `/lycheegallery glow` |
| --- | --- |
| ![取色盘、渐变、按键录入与排序](docs/screenshots/zhCN-settings.png) | ![图标、按钮与读条的发光效果](docs/screenshots/zhCN-glow.png) |

</details>

## 下载

**[下载含 MIT 许可证的完整套件](https://github.com/Follen/LycheeUI/releases/download/v2.0.1/LycheeUI-2.0.1-bundle.zip)**。解压后按下表选择其中的 ZIP，校验值见套件内的 `SHA256SUMS.txt`。开发工具留在开发目录，游戏里只安装插件。

[2.0.1 发布页](https://github.com/Follen/LycheeUI/releases/tag/v2.0.1)提供[文件校验值](https://github.com/Follen/LycheeUI/releases/download/v2.0.1/SHA256SUMS.txt)。再分发时保留 [LICENSE](LICENSE)。

| 你的目标 | 下载 | 放在哪里 |
| --- | --- | --- |
| 先看效果 | [LycheeGallery.zip](https://github.com/Follen/LycheeUI/releases/download/v2.0.1/LycheeGallery.zip) | `Interface/AddOns/LycheeGallery/` |
| 随自己的插件分发 | [LycheeUI-2.0.1-embed.zip](https://github.com/Follen/LycheeUI/releases/download/v2.0.1/LycheeUI-2.0.1-embed.zip) | `MyAddon/Libs/LycheeUI/` |
| 让多个插件依赖同一份库 | [LycheeUI-2.0.1.zip](https://github.com/Follen/LycheeUI/releases/download/v2.0.1/LycheeUI-2.0.1.zip) | `Interface/AddOns/LycheeUI/` |
| 新建、检查或编译插件 | [LycheeUI-2.0.1-sdk.zip](https://github.com/Follen/LycheeUI/releases/download/v2.0.1/LycheeUI-2.0.1-sdk.zip) | 开发目录中的 `LycheeUI-SDK/` |
| 交给 Agent 开发 | [lycheeui-addon-2.0.1.zip](https://github.com/Follen/LycheeUI/releases/download/v2.0.1/lycheeui-addon-2.0.1.zip) | 与 SDK 并排解压，或安装到 Agent 的技能目录 |

从 1.x 升级请先读[迁移手册](docs/v2.md#1-从-1x-迁移)。2.x 使用 `_G.LycheeUI2`。旧版可以共存，升级嵌入库时请整体替换，避免混用不同版本的文件。

## 插件开发者

### 新建一个可点击的插件

在 SDK 根目录或仓库根目录运行下面三条命令。需要 Node.js 24.2+ 和 Lua 5.1。可用 `LUA51` 指定解释器。生成器会在上一级目录新建 `TrailKit/`，已有同名目录时会停止。

```sh
node skills/lycheeui-addon/scripts/new-addon.mjs ../TrailKit --library . --interface 120107
node tools/agent.mts check ../TrailKit --strict
node tools/build.mjs ../TrailKit --mode auto --strict
```

把 `dist/TrailKit.zip` 解压到 `Interface/AddOns/`。在游戏里输入 `/trailkit`，点「标记就绪」，再点「切换配色」。关闭重开后状态应保留。源码在 `../TrailKit/Main.lua`，编译器只修改打包副本。

### 在自己的插件中使用

**手工嵌入**也可以直接写 Lua。解压嵌入包，把整个 `LycheeUI/` 放进 `MyAddon/Libs/`。保留同一级的 `embeds.xml`、`Runtime/`、`Media/` 和 `LICENSE`。以正式服 12.1.7 为例，`MyAddon.toc` 先加载库，再加载插件。

```toc
## Interface: 120107
## Title: MyAddon
Libs\LycheeUI\embeds.xml
Main.lua
```

使用**独立依赖**时，把嵌入行换成 `## Dependencies: LycheeUI`，并安装独立包。下面的 [Main.lua 示例](examples/quickstart.lua)同时支持两种加载方式。

<details>
<summary>展开完整 Main.lua · 点击按钮切换徽章和选中状态</summary>

```lua
local addon, ns = ...
local L = assert(ns.LycheeUI or _G.LycheeUI2)
assert(L.version >= 20105)
local ui = L:CreateContext({
    addon = addon,
    media = not ns.LycheeUI and L.media or nil,
    liveColors = true,
})
local C = ui.C
local box = CreateFrame("Frame", nil, UIParent)
box:SetSize(340, 100)
box:SetPoint("CENTER")
C.Classes(box, "bg-canvas rounded-xl shadow-md")
local status = C.Tag(box, "Ready", {tone = "success", icon = "mono-confirm"})
status:SetPoint("LEFT", 24, 0)
local enabled = false
local action = C.Button(box, "Enable", 138, function(button)
    enabled = not enabled
    button:SetActive(enabled)
    status:SetTone(enabled and "brand" or "success")
    status:SetText(enabled and "Active" or "Ready")
end, {
    classes = "bg-interactive hover:bg-interactive-hover selected:bg-selected selected:hover:bg-selected-hover selected:pressed:bg-selected-pressed label-content",
})
action:SetPoint("RIGHT", -24, 0)
box:SetScript("OnHide", function() ui:Hide() end)
box:SetScript("OnShow", function() ui:Resume() end)
ns.ui, ns.box, ns.action, ns.status = ui, box, action, status
```

</details>

用 `C.Button(...)` 创建控件，用 `button:SetActive(true)` 改状态。同一个窗口组可共用一个 Context。窗口隐藏时调用 `ui:Hide()`，重开时调用 `ui:Resume()`，复用原控件。

### 按使用场景找组件

| 现在要做什么 | 组件与示例 |
| --- | --- |
| 操作、选择与状态 | Button、Segmented、ChipGroup、[Badge、Tag、BadgeGroup](docs/badges.md) |
| 列表、搜索与历史 | [VirtualList、VirtualGrid、DataTable、Tree、CommandPalette、LogView](docs/v21.md) |
| 数值、趋势与图标 | [ProgressRing、SegmentedBar、RangePlot、ColumnChart、IconSlot、ActionSlot](docs/layers.md) |
| 计时、冷却与提醒 | [TimerBar、TimerRing、CooldownOverlay、EventTimeline](docs/timers.md) · [Glow](docs/glow.md) |
| 取色、排序与浮层 | [ColorPicker、GradientPicker、KeyRecorder、ReorderList、Popover](docs/settings.md) |
| 布局与原生控件 | [Row、Column、Box、Container、NativeFrame、NativeInput](API.md) |

[24 类场景](docs/scenarios.md) · [14 页组件地图](docs/emulator.md) · [组件签名与选项](docs/api-index.md) · [设计规范](DESIGN.md)

### 样式、主题与私有材质

- **工具类**　`C.Classes(frame, "bg-canvas rounded-xl")` 可直接装饰已有控件。`selected:hover:bg-selected-hover` 只在选中且悬停时生效。`C.Container(parent, "panel")` 配合 `w-120 @360/panel:w-160`，面板宽度达到 360 时把子控件宽度从 120 改为 160。[样式与组合状态](docs/styles.md)
- **主题**　只换颜色用 `liveColors=true` 和 `ui:SetColors(patch)`。还需要改变字号、间距、圆角或动效时用 `liveTokens=true` 和 `ui:SetTokens(patch)`。`ui:ResetTokens()` 可恢复初始值。[八组 Token](docs/tokens.md)
- **材质**　为整个主题、某类控件或单个实例指定自己的图片、图集切片和遮罩。[材质手册](docs/materials.md)和 [StudioKit](examples/StudioKit) 演示如何换肤、复用和还原。

### 编译与打包

普通 Lua 可直接加载。构建时推荐先选 `auto`，小插件可能保留动态样式。`static` 预编译可确定的规则，计算出来的值仍交给 Lua。`dynamic` 保留运行时解析。`compiled` 表示编译的样式数，`materials.compiled` 单独报告材质结果。[编译器与 SDK 手册](docs/compiler.md)

```sh
node tools/build.mjs examples/LycheeDemo --mode static --strict
node tools/build.mjs examples/StudioKit --mode auto --strict
node tools/build.mjs examples/LycheeGallery --mode dynamic --strict
```

三个示例包都写入 `dist/`。在 [LycheeDemo](examples/LycheeDemo) 里试容器断点，在 [StudioKit](examples/StudioKit) 里试换肤，在 [LycheeGallery](examples/LycheeGallery) 里看组件组合。

## Agent

**[从 SKILL.md 开始](skills/lycheeui-addon/SKILL.md)** · [中文接入规范](docs/agent-guide.md) · [English guide](docs/agent-guide.en.md) · [维护库的约定](AGENTS.md)

1. **确认范围**。先读目标插件的 TOC、`embeds.xml`、现有 Context 和界面封装。保留业务回调、存档、翻译与受保护操作。只改目标插件的源码和私有资源。
2. **核对工具**。将 SDK 与 Skill 并排解压。从 `LycheeUI-SDK/` 运行下列命令，把 `../MyAddon` 换成目标插件根目录。只使用 SDK 内置的 Skill 时，把首行最后的路径换成 `skills/lycheeui-addon`。
3. **执行与验收**。先检查退出码，再读预检 JSON 中的 `docs.build` 和 `installedSkill`。遇到版本差异先保留本地定制，选择配套文件。查当前版签名和材质槽后再写界面。检查、编译和安装测试都针对同一份插件。

```sh
node tools/release.mjs --preflight --installed-skill ../lycheeui-addon
node tools/agent.mts component Button
node tools/agent.mts materials Button
node tools/agent.mts check ../MyAddon --strict
node tools/agent.mts skin ../MyAddon --strict
node tools/build.mjs ../MyAddon --mode auto --strict
```

> **可直接交给 Agent 的任务**
>
> 用 LycheeUI 为「目标插件」实现「页面与交互」。先查已有版本和回调，按现有风格复用主题。检查正常、悬停、按下、选中、禁用、缩放与隐藏重开。交付修改位置、安装包路径、已执行的检查，并分开列出模拟器和真机结果。

## 性能与客户端

固定行高列表只改一条内容时用 `list:PatchKey(key, render)`。同一帧只需最终值的更新可用 `ui:QueueUpdate(key, fn, a, b, c)` 合并。点击和逐条日志需保留每次事件。避免在每帧回调里拼接工具类或重建控件。

[Client Gate](Runtime/Core/ClientGate.lua) 按能力选择实现。2.0.1 的加载序号 `20105` 用于多插件混装。TOC 包含正式服 `120107 / 120105 / 120100`、无限服 `16001`、怀旧服 `50504`、经典旧世 `11509`、周年服 `20506` 和时光服 `38002`。

8 份接口快照通过静态检查。画面与交互在正式服 `120107` 模拟器中验证。实机战斗限制、显存和游戏帧率需在目标客户端另测。[可复现压测与完整验收](docs/compiler-audit.md) · [变更记录](CHANGELOG.md)

## 仓库与验证

维护库时修改 `Runtime/`。`Assets/` 生成通用素材，`Media/` 和 `embeds.xml` 随运行库分发。从仓库根目录运行以下命令，检查代码并生成两个运行包、SDK 和 Skill。

```sh
node tests/verify_snapshot.mjs
node Assets/verify.mjs
node tools/check-docs.mjs --run
node tools/test.mjs
node tools/release.mjs --all
node tools/release.mjs --check
```

`--all` 在本地构建，`--check` 只读核对。画廊由前面的示例构建命令单独生成。[更多验证步骤](docs/agent-guide.md) · [画面复测](docs/emulator.md)

## 许可证

LycheeUI 的代码、内置图标、图集、文档、SDK、示例和 Agent Skill 统一采用 [MIT 许可证](LICENSE)。分发副本或其中的重要部分时，请保留版权和许可声明。
