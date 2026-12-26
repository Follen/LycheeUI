# 在宿主插件里用 LycheeUI

LycheeUI 2.0.1 · Build 20105

## 1. 接入与项目边界

先找出已有插件从哪个 TOC 或 XML 引入 UI、何时建立 Context、哪个窗口拥有菜单和焦点。保留宿主的命名空间、事件系统、翻译及业务模型。新建时可从 [Main.lua](../assets/Main.lua) 开始，示例的就绪状态只存在于当前插件会话。

### 内嵌库，适合直接分发

将同一份运行库的 `embeds.xml`、`Runtime/`、`Media/` 和 [MIT 许可证](../LICENSE) 放在 `TrailKit/Libs/LycheeUI/`，保留原相对路径。独立依赖模板保留 `LICENSE-LycheeUI.txt`。保留宿主自己的许可证。`TrailKit/TrailKit.toc` 内容如下。已有工程只补需要的条目，保留其他依赖、存档和多个客户端的不同入口。

```toc
## Interface: 120107
## Title: TrailKit
Libs\LycheeUI\embeds.xml
Main.lua
```

宿主文件通过 `local addon, ns = ...` 得到真实插件名与私有表。入口只引入一次并排在创建 Context 之前。使用 XML 的工程可在现有 XML 内按相对路径 Include 同一个库。不要再在 TOC 重复引入。非默认嵌入位置要把对应的素材目录传给 `media`，路径以反斜杠结尾。

### 独立依赖，适合已有独立安装的工程

```powershell
node "$Skill/scripts/new-addon.mjs" "$Addon" --interface 120107 --standalone
```

上面是新建时的另一种选择，使用尚未存在的目标目录。手动接入时在 TOC 声明 `## Dependencies: LycheeUI`，省掉嵌入行，按依赖顺序加载独立版。模板优先读 `ns.LycheeUI`，独立加载时取 `_G.LycheeUI2` 与独立库的 `L.media`。保持独立依赖分发时使用宿主原有打包方式。源库的 `build.mjs` 会嵌入运行库，已有的硬依赖声明仍会保留。

### 最小业务代码

下面是独立片段，放入已经引入库的插件。实际工程已有 Context 时复用它。工厂用点，实例方法用冒号。

```lua
local addon, ns = ...
local L = assert(ns.LycheeUI or _G.LycheeUI2)
local ui = L:CreateContext({
    addon = addon,
    media = not ns.LycheeUI and L.media or nil,
    liveColors = true,
})
local C = ui.C
local host = CreateFrame("Frame", nil, UIParent)
host:SetSize(320, 96)
host:SetPoint("CENTER")
C.Classes(host, "bg-canvas rounded-xl")
local selected = false
local button = C.Button(host, "Select", 144, function(b)
    selected = not selected
    b:SetActive(selected)
end, { classes = "bg-interactive hover:bg-interactive-hover selected:bg-selected selected:hover:bg-selected-hover label-content" })
button:SetPoint("CENTER")
host:SetScript("OnHide", function() ui:Hide() end)
host:SetScript("OnShow", function() ui:Resume() end)
ns.ui, ns.host = ui, host
```

将上下文生命周期挂到整个独立窗口组。若多个子面板共用 Context，隐藏其中一页时不要暂停仍显示的其他页面。原生窗口已挂脚本时使用 `HookScript` 追加，按钮动作优先传工厂回调。控件可照常使用 `SetPoint` 等公开原生方法。通过 `NativeFrame`、`NativeButton` 或 `NativeInput` 借用已有对象时，按当前版本 `API.md` 的契约归还。

## 2. 从需求找到真实组件

| 场景 | 优先查询 | 在源库中查 |
|---|---|---|
| 面板、按钮、表单、分段选择 | `C.Button`、`C.Segmented`、`C.Edit`、`C.Box`、`C.Container` | `API.md`、`docs/styles.md` |
| 大量结果与背包格子 | `C.VirtualList`、`C.DataTable`、`C.VirtualGrid` | `docs/v21.md` |
| 首领技能条、倒计时和重叠事件 | `ui:CreateTimerSet`、`C.TimerStack`、`C.EventTimeline` | `docs/timers.md` |
| 圆环、头像、角标及操作图标 | `C.ProgressRing`、`C.IconSlot`、`C.Tag`、`C.Sprite` | `docs/layers.md`、`docs/badges.md`、`docs/v2.md` |
| 发光、技能提示及轮廓 | `C.Glow`、`C.ActionSlot` | `docs/glow.md` |
| 换色、按键与排序 | `C.ColorPicker`、`C.KeyRecorder`、`C.ReorderList` | `docs/settings.md` |

`tools/agent.mts component` 查工厂。Context 方法和组件实例方法再查 `API.md`、专题文档与实际声明。先确认返回对象、回调参数、默认值和释放行为。库没有覆盖的需求可以组合原生控件和已有组件。业务素材由宿主提供，私有图集用 `ui:RegisterAtlas`。优先沿用宿主的 UI 适配层。

## 3. 样式、主题与性能

- 缺省沿用荔枝黑红语义色和组件间距。选中、悬停、按下、禁用分别表达。优先用 `selected:hover:` 等组合条件。已有外观满足要求时直接用组件默认值。用工具检查支持的属性和插槽。
- `C.Classes(target, classes)` 会替换前一次声明，将需要共存的规则一次交给它。固定规则优先写字面量。根据业务值选择的规则可用预建表或运行时组合。动态类名应来自受控的业务映射。
- 实时颜色按需开启 `liveColors=true`。`ui:SetColors({primary={0.035,0.45,0.39,1}})` 只影响当前 Context。`ui:SetColors({primary=false})` 恢复初始主色。自绘对象需要跟随换色时查 `BindColor` 和 `UnbindColor`。固定十六进制颜色不会跟随语义色变化。用 `ui:GetToken` 读取，避免直接改主题表。
- 对字号、圆角、间距、动画等非颜色字段，先查当前版本公开的更新入口。`SetColors` 只用于颜色。几何变化按影响范围重排，保留焦点、选择和滚动位置。没有热更新支持时在首次构造时传递主题，避免承诺已有实例会自动更新。
- 优先延迟构造低频页面。高频更新只写变化值，虚拟行复用时清理原业务键、图标、计时、发光与菜单。避免在 `OnUpdate` 中创建组件、解析样式或重复创建动画。用共享时间源和公开动效入口。停用时清理订阅并复用对象。
- 插件负责数据、持久化和受保护操作。客户端分支沿用 `ui.Client:Has` 已声明的能力和公开回退。对战斗环境、原生计时和受限值用目标客户端验证。静态 API 声明只说明可查到该接口。

## 主题与材质

默认静态主题无跟踪，纯颜色选 `liveColors`，跨类别选 `liveTokens`，图片另开 `materials={}`。以下是独立入口，已有页面复用原 Context。

```lua
local addon,ns=...
local L=assert(ns.LycheeUI or _G.LycheeUI2)
local ui=L:CreateContext({
  addon=addon,media=not ns.LycheeUI and L.media or nil,
  liveTokens=true,materials=ns.Materials or {},
})
local button=ui.C.Button(UIParent,"Apply",128)
button:SetPoint("CENTER")
ui:SetTokens({primary={.12,.54,.46,1},buttonRadius=8})
ui:SetMaterial(button,"surface",{file=130871,tint="primary"},"hover")
ui:SetMaterial(button,"surface",nil,"hover")
ui:ResetTokens()
```

用 `ui:BindTokens(host,{"controlGap"},writer)` 处理自绘几何，清理时 `ui:UnbindTokens(host)`。显式尺寸保持固定。组合控件先查 `materials VirtualList`，把行材质交给 ListRow。材质从默认、插件、类型到实例逐层覆盖。同状态传 nil 恢复继承。遮罩、九宫格、圆环和发光要按 `docs/materials.md` 的格式。先注册宿主图集再引用私有名称。复用时校验清除和状态退出。先记录原始 Token 和画面，切换尺寸或材质后执行复位。主色随宿主主题变化，不能把 StudioKit 的主色写成所有插件的期望值。

## 输入框

用 `field:SetValue(text)` 回填搜索、数字或普通输入框。通过搜索框自己的 `onChange` 筛选。点击清空只通知一次。无需按客户端加分支、直接切换占位文字、手动调用事件脚本或逐帧检查。原生输入使用 `C.NativeInput` 时由原控件保管文本。
