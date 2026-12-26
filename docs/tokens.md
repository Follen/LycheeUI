# 八类主题参数 · Live design tokens

[中文接入](agent-guide.md) · [English guide](agent-guide.en.md) · [材质 / Skins](materials.md) · [实例 / Working example](../examples/StudioKit/Main.lua)

每个插件用一个或若干独立 Context，共享的默认表只读。只需静态主题时传 `theme`，不建立动态订阅。只换颜色用 `liveColors=true` 和 `ui:SetColors`。需要其他参数时用 `liveTokens=true`，它同时开启颜色订阅。材质跟踪由 `materials` 或 `liveMaterials` 独立控制。快速读取单个值用 `ui:GetToken(key)`。枚举 `ui.Theme` 会展开所有默认值。

Keep contexts private to the host. Pass `theme` alone for a static skin. Choose `liveColors=true` and `ui:SetColors` for palette editing, or `liveTokens=true` for colors and all seven other groups. Opt into materials separately. Prefer `ui:GetToken(key)` for individual reads. Accessing the entire `ui.Theme` materializes the defaults.

| 类别 / Category | 例 / Example | 已绑定的目标 / Bound targets |
| --- | --- | --- |
| 颜色 color | primary, selectedText, match | 文字、图形、图标与材质染色 / text, fills, icon and material tints |
| 排版 typography | font, buttonFontSize, buttonLineHeight | 通过字体工具绑定的控件，整行文字测量 / tracked fonts and dependent measurements |
| 间距与密度 spacing | controlGap, buttonHeight, listRowHeight | 使用参数名的 Row、Column、Box 和默认行高 / token dimensions and default row height |
| 圆角 radius | buttonRadius, listRadius, badgeRadius | Panel、按钮、徽章和已绑定的样式 / panels, buttons, badges and bound rules |
| 边框 border | borderWidth | 引用该值的边框，保留实例固定宽度 / token-based borders |
| 阴影与层级 elevation | shadowExtent, shadowSmallAlpha | 阴影几何与透明度，原生框体层级由宿主管理 / shadow placement and alpha, host-managed frame levels |
| 动效 motion | feedbackDuration, spinPeriod | 用参数指定的动效，已指定的秒数优先 / named durations, explicit seconds take precedence |
| 发光 glow | glowSpeed, glowIntensity | 活动发光的速度与强度 / speed and intensity of active glows |

## 可执行示例 · Runnable example

```lua
local addon, ns = ...
local L = assert(ns.LycheeUI or _G.LycheeUI2)
local ui = L:CreateContext({
  addon=addon, media=not ns.LycheeUI and L.media or nil,
  liveTokens=true, themeDefaults={toolGap=8},
})
local strip = CreateFrame("Frame",nil,UIParent)
strip:SetPoint("CENTER")
strip:SetHeight(48)
local action = ui.C.Button(strip,"Apply")
action:SetPoint("CENTER")
ui:BindTokens(strip,{"buttonWidth","toolGap"},function(frame,ctx)
  frame:SetWidth(ctx:GetToken("buttonWidth")+2*ctx:GetToken("toolGap"))
end)
local writes,changed,layouts=ui:SetTokens({
  primary={.12,.54,.46,1}, buttonWidth=160, toolGap=12,
  buttonFontSize=16, buttonRadius=10, borderWidth=2,
  shadowExtent=28, spinPeriod=.9, glowIntensity=.78,
})
assert(strip:GetWidth()==184 and action:GetWidth()==160)
ui:SetTokens({toolGap=false})
assert(strip:GetWidth()==176)
ui:UnbindTokens(strip)
ui:ResetTokens()
```

1. **一批提交**。`SetTokens(patch)` 先校验输入。按返回顺序得到颜色写入和参数回调的合计数、有效变化项数、提交布局数。写入数不等于底层绘制调用数。相同生效值不重画。`false` 解除对应动态覆盖，恢复创建时的值或别名关联。`ResetTokens()` 清空这两类动态覆盖。避免在回调里再次提交。
2. **明确作用范围**。`BindTokens(host,keys,writer)` 用于非颜色参数。首次同步 `writer(host,ui,nil)`，之后按批传变化键集合。`BindColor(region,key,writer)` 首次及变色时传 `writer(region,rgba)`。每个宿主的同类自定义绑定重新注册会替换前一个。回收前用 `UnbindTokens` 或 `UnbindColor` 解除。命名参数和已登记控件能动态更新。显式数字、已经复制出来的业务值、自绘几何和没有登记的构造参数由宿主更新。`media`、私有类、配方、组件结构和遮罩是否存在在创建时确定。
3. **状态优先级**。悬停、按下或选中态拥有的属性在退出后读取新主题。保留显式传入的动画周期。支持改变播放速率的原生轨道连续播放，受限客户端按 [Client Gate](../Runtime/Core/ClientGate.lua) 的可用能力处理。动态主题不重建按钮和列表。不同产品的实际动画精度需在目标客户端复核。

1. **Batch**. `SetTokens(patch)` validates the candidate. It returns the combined count of color writes and token callbacks, changed values and committed layouts. This first value is not a renderer call count. Pass `false` for one override or `ResetTokens()` to clear live overrides including colors. Avoid recursive changes from callbacks.
2. **Scope**. For scalar tokens, `BindTokens(host,keys,writer)` calls `writer(host,ui,nil)` immediately and provides dirty keys on later batches. For colors `BindColor(region,key,writer)` calls `writer(region,rgba)` immediately and on change. Rebinding the same target replaces the consumer binding. Use `UnbindTokens` or `UnbindColor` on release. Update literal numbers, copied values, custom geometry and unregistered construction fields explicitly. Media roots, private utilities, recipes, widget structure and mask creation are fixed at construction.
3. **State ownership**. A temporary state keeps its own values and restores the updated theme on exit. Explicit animation periods stay fixed. Supported native tracks change playback speed in place. Verify motion fidelity on the target product.

查询 / Inspect with `node tools/agent.mts token buttonRadius`, `node tools/agent.mts tokens` or `L:GetThemeSchema()`. [动态回归 / Batch tests](../tests/live_tokens.lua) · [控制器恢复 / Ownership tests](../tests/live_style_state.lua) · [运行时 / Runtime](../Runtime/Styles/Tokens.lua)
