# 图标、数值和图层 · Icons, bars and layers

下面的示例只负责显示。把示例图标 ID、计时和数值换成插件提供的普通数据。图标槽的角标按需显示，与按钮的选择状态分开。

Use ordinary data provided by the addon. The example ID, timing and numbers are placeholders. Icon overlays are opt-in and independent of button selection.

```lua
local addon, ns = ...
local ui = ns.LycheeUI:CreateContext({addon=addon})
local C = ui.C
local parent = CreateFrame("Frame", nil, UIParent)
parent:SetSize(360, 180)
parent:SetPoint("CENTER")
local slot = C.ActionSlot(parent, {size=44, countPoint="BOTTOMRIGHT", badgePoint="TOPRIGHT"})
slot:SetPoint("TOPLEFT")
slot:SetItem(135812, 4, "F", "warning", false, {
    badge="!", badgeColor="warning",
    cooldown={start=ui.Client:Now(), duration=10},
    glow="button",
})
local strip = C.IconStrip(parent, 4, {size=32, gap=6, direction="right", overflow="badge"})
strip:SetPoint("LEFT", slot, "RIGHT", 24, 0)
strip:SetItems({
    {sprite="role-tank", count=3},
    {sprite="role-healer", desaturated=true, alpha=.45},
    {sprite="role-dps"},
    "mail", "timer",
})
local meter = C.Meter(parent, {
    width=300, height=12, color="primary", absorbColor="blue",
    absorbMode="overlay", total=100,
    ticks={25, 50, {value=75, color="warning", thickness=2}},
})
meter:SetPoint("TOPLEFT", 0, -64)
meter:SetValue(40, 100, 60, 25)
local bar = C.SegmentedBar(parent, 5, {
    width=300, height=10, direction="right",
    thresholds={20, 40, {value=60, color="warning"}, 80, 100},
    value=65,
})
bar:SetPoint("TOPLEFT", meter, "BOTTOMLEFT", 0, -20)
```

## 图标与冷却 · Icons and cooldown

| 接口 · API | 使用方式 · Behavior |
| --- | --- |
| `C.ActionSlot(parent, options)` | `:SetItem(file, count, binding, border, disabled, extras)`。新物品省略附加项会清理旧图层。 Omit extras when rebinding to clear stale layers. |
| `C.IconSlot(parent, sprite, options)` | `:SetItem(name, count, opts)` 接受 `style`、`badge`、`cooldown`、`glow`。Pass `nil` as the name to clear the slot. |
| `:SetCount(count)` | 数字大于 1 才显示，可传自定义短文字。Use a string such as `"9+"` for a literal cap. |
| `:SetBadge(value, color, point)` | 字符串或数字显示为角标，`true` 明确请求状态点，`nil` 清除。Use [Badge](badges.md) for a standalone label or capped counter. |
| `:SetCooldown(start, duration, rate)` | 时间基准为 `ui.Client:Now()`。Clear with `:ClearCooldown()`. See [timers](timers.md). |
| `:SetGlow(spec)` | 支持预设名或配置表。`:ClearGlow()` stops and `:TriggerGlow()` replays a bound effect. See [Glow](glow.md). |
| `:Clear()`, `:Release()` | 清空后可复用，永久停用才释放。Clear to reuse. Release at final disposal. |

`IconStrip` 的 `direction` 可以是 `right`、`left`、`up` 或 `down`，用 `:SetDirection` 切换。`overflow` 默认 `error`，也可选 `clip` 或 `badge`。溢出计数会占最后一格，示例显示三个图标和 `+2`。用 `:SetItems(names, styles)` 或传入上例的条目表，返回发生变化的格数。职责补齐时，把该项重新传为原色图标即可。

The strip supports four directions. Overflow defaults to an error. Use `clip` to truncate or `badge` to reserve the last slot for the hidden count. The example shows three icons and `+2`. Rebind a missing role with its plain sprite to clear desaturation. Only slots with cooling or glowing layers need an additional host frame.

## 进度与趋势 · Progress and trends

1. `ProgressBar` 和 `ProgressRing` 适合单值，`StackedBar` 用来对比构成。`Meter:SetValue(value, total, forecast, absorb)` 的预测值是目标总量。示例从 40 到 60，吸收层再向后 25。三参数更新保留已有吸收值。`SetAbsorb(value, total)` 可单独更新。
2. `Meter:SetAbsorbMode("clamp")` 默认在上限裁掉溢出，`"overlay"` 允许满条时从末端向内覆盖。`:SetTicks(ticks, total)` 与 `:SetThreshold` 可并用。`:SetReverse(true)` 同步翻转主条、预测、吸收和刻度。
3. `SegmentedBar:SetThresholds(list)` 按每格数值点亮。示例 65 点亮三格。`nil` 恢复按格数计。支持 `:SetDirection` 和 `:SetColor(on, off)`。
4. `ColumnChart` 与 `RangePlot` 用 `:PatchSamples(data, first, last)` 更新已知变化的连续样本。传完整数据和从 1 开始的闭区间。长度变化会重新分桶。

For a single value use a progress bar or ring. For proportions use a stacked bar. A meter forecast is the predicted total. Absorb starts after the larger of the current and predicted values. Clamp clips overflow. Overlay keeps absorb visible on a full bar. Reversing a meter mirrors every layer. Segment thresholds accept numbers or `{value, color, off}` records. Supply the complete array and one-based inclusive indices to patch plot samples. Length changes rebuild all buckets.

[图层实现 · Layers](../Runtime/Widgets/Widgets.lua) · [图表 · Charts](../Runtime/Widgets/Charts.lua) · [示例画面 · Gallery](emulator.md)
