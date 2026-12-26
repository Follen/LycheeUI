# 样式与交互 · Styles and interaction

在插件的私有 Context 中组合样式。每个 Context 独立解析自己的主题和别名。下面的按钮随容器宽度变化，鼠标进入父级时改变文字颜色。示例直接加载嵌入版库，完整入口见 [LycheeDemo](../examples/LycheeDemo/Main.lua)。

Create a private context per addon. Its local aliases and theme stay isolated. This example uses the embedded library, sizes a selected button from the containing panel and changes its text color when the pointer enters the panel.

```lua
local addon,ns=...
local L=assert(ns.LycheeUI)
local ui=L:CreateContext({
 addon=addon,liveColors=true,reducedMotion=true,
 themeDefaults={linkColor={.38,.75,1,1}},
 utilities={pill="rounded-full bg-card label-content hover:bg-interactive-hover"},
})
local C=ui.C
local panel=CreateFrame("Frame",nil,UIParent)
panel:SetSize(380,96)
panel:SetPoint("CENTER")
C.Container(panel,"panel")
C.Group(panel,"bar")
local button=C.Button(panel,"Save",100,nil,{classes=[[
 pill @360/panel:w-160 group-hover/bar:label-$linkColor
 selected:bg-selected selected:hover:bg-selected-hover selected:pressed:bg-selected-pressed
]]})
button:SetPoint("CENTER")
button:SetActive(true)
ui:SetColors({primary={.29,.54,.88,1}})
ui:FlushLayouts()
```

## 写法速查 · Utility reference

| 用途 / Intent | 写法 / Examples | 行为 / Behavior |
| --- | --- | --- |
| 表面 / Surface | `bg-canvas bg-card bg-interactive bg-selected` | 同一条件、同一属性按声明顺序覆盖。Last declaration for the same property in a condition wins. |
| 调色 / Colors | `label-content icon-subtle text-tint bg-brand-800/60 bg-$linkColor bg-[#24303ACC]` | `/60` 表示透明度 60%，十六进制为 RGB 或 RGBA 各两位。Opacity is a percentage. A literal stays fixed. |
| 轮廓 / Edges | `rounded-none rounded-lg rounded-full border-2 border-line shadow-sm` | 线宽和颜色分开设置。Full radius is clamped by the short edge. |
| 字体 / Type | `text-sm text-[17] leading-22 text-center truncate font-medium` | 字重需要宿主提供对应 `fontWeights` 字体文件。Supply font files for alternate weights. |
| 尺寸 / Sizing | `w-1/2 h-[33.5%] size-32 min-w-[43.5] max-h-160` | 数值是游戏逻辑单位，比例由布局容器计算。Numbers use UI units. Fractions require a layout reference. |
| 留白 / Spacing | `p-2 px-12 pb-7 gap-5 line-gap-8` | 水平各 12、顶 2、底 7，内边距由容器消费。Insets apply to children of a layout. |
| 排列 / Layout | `flex-row items-start md:flex-col grow-1 shrink-1 basis-80` | `C.Box` 或 `mode="flex"` 的行列。Apply these to a box or its items. |
| 层级 / Layering | `strata-dialog z-9 overflow-hidden opacity-85 duration-120` | `z` 是帧层级，`duration` 单位毫秒。Level applies within a strata. Duration uses ms. |
| 状态 / States | `selected:hover:bg-selected-hover disabled:opacity-40` | 状态同时成立才生效。Every term must match. |
| 父级 / Parent | `group-hover:icon-accent group-selected/bar:label-contrast` | 缺省指直接父级。命名时寻找对应的祖先。Name a group to target a specific ancestor. |

1. `L:GetUtilityCatalog()` 返回词表、颜色和断点。`ui:GetThemeField("primary")`、`L:GetColorSchema()` 和 `L:GetTypographySchema()` 可查类型与派生关系。8 个色系为 `neutral brand success warning danger info violet cyan`，各有 `50 100 200 300 400 500 600 700 800 900 950`。优先使用语义色。即使 `bg-brand-600` 恰好与主题色相同，换肤时也保持自己的色阶。
2. `C.Classes(target, classes, slots)` 可用于已有 Frame、文字或组件。它替换上一次声明。把要同时生效的完整样式写在一起，重复传入同一个表时将它视作只读。自定义控件用 `C.Style` 绑定真实插槽。不要对没有图标槽的目标传图标类。
3. `ui:SetColors({primary=false})` 恢复创建时的主题。`ui:ResetColors()` 清除全部实时覆盖。设置同色的别名也会让它独立于来源，传 `false` 可恢复跟随。传入的 RGB(A) 每通道范围 0 到 1。`liveColors=true` 跟踪颜色，`liveTokens=true` 还跟踪其他七组参数，见[动态参数](tokens.md)。自绘对象用 `ui:BindColor` 和 `ui:UnbindColor`。不要直接修改 `ui.Theme`。
4. 选中按钮默认靠底色和文字区分，需要额外标记时才传 `selectionMark=true`。列表的细条由行组件负责。搜索结果高亮走 `match`。徽章用 [Badge / Tag](badges.md)。

See [live token updates](tokens.md) and [custom materials](materials.md). Use the returned catalogs to discover valid tokens. Prefer semantic colors for theme-aware views. Each call to `C.Classes` replaces the previous declaration. Treat table inputs as immutable. A style can only target slots that exist. Opt into live colors when editing a theme, then call `SetColors` with normalized RGB(A). Use `false` to remove a live override, including one that pins an alias to its current color. Releasing an element or custom binding detaches its subscriptions. The extra selection dot on buttons requires `selectionMark=true`.

## 组合与响应式布局 · Conditions and layout

- 冲突时按 `selected → checked → hover → pressed → focus → disabled` 逐级覆盖。组合按最强的本地状态排序，同级用条件数、规范名称稳定排序。父级条件不提升本地状态优先级。例如 `selected:hover` 覆盖单独 `hover`，单独 `pressed` 又会覆盖它。不要重复状态或同时使用冲突的 `pressed:disabled`。每个组合最多 8 个状态。
- `md:` 在容器宽度达到 640 时生效。`max-md:` 只在低于 640 时生效。`@360/panel:` 按命名容器测量。`xs sm md lg xl 2xl` 对应 `320 480 640 860 1080 1320`，分别可由 `breakXs` 至 `break2xl` 覆盖。每条规则最多 32 个条件分支。需要同步读几何时调用 `ui:FlushLayouts()`，常规更新留给合并调度。
- 移动父级后调用 `C.RefreshGroups(target)` 与 `C.RebindLayout(target)`。改变内容尺寸后按需调用 `C.InvalidateLayout(target)`。排查有意外裁切或换行时查 `C.ExplainLayout(target)`。永久移除用 `C.ReleaseBox`、`C.ReleaseContainer`、`C.ReleaseElement` 或组件自己的 `Release`。

Local states are applied from selected through disabled in the order above. The highest local state wins, followed by number of matching terms and canonical name for ties. Parent-only terms rank below local states. Minimum widths are inclusive. Maximum widths are exclusive. Breakpoints use container width, so two windows can use different layouts at the same screen resolution. Refresh bindings after reparenting and flush only before a synchronous geometry read.

[布局与容器示例 / Layout tests](../tests/utilities.lua) · [状态与分组 / Compound states](../tests/compound.lua) · [实时换色对照 / Live comparisons](../tests/live_incremental.lua) · [编译与工具 / Tooling](compiler.md)
