# 徽章与计数 · Badges and counts

`C.Badge` 与 `C.Tag` 是同一个工厂。徽章用来读状态，按钮用来执行操作，可多选的标签用 `C.ChipGroup`。默认高度 24，文字自动量宽。普通选中按钮不附带红点。图标槽上的 `SetBadge` 另见[图标与图层](layers.md)。

`Badge` and `Tag` are the same factory. Use badges for status, buttons for actions and `ChipGroup` for interactive selection. Labels fit their text at a default height of 24. An active button has no leading dot. For icon overlays see [layers](layers.md).

```lua
local addon, ns = ...
local ui = ns.LycheeUI:CreateContext({addon=addon, liveColors=true})
local C = ui.C
local row = CreateFrame("Frame", nil, UIParent)
row:SetSize(340, 130)
row:SetPoint("CENTER")
local label = C.Tag(row, "Ready", {tone="success", icon="mono-confirm"})
label:SetPoint("TOPLEFT")
local action = C.Button(row, "Messages", 140)
action:SetPoint("TOPRIGHT", -10, -2)
local inbox = C.Badge(action, 12, {height=20, max=99, point="TOPRIGHT", x=-4, y=-2})
local line = C.BadgeGroup(row, {
    "Solo",
    {text="Available", tone="success"},
    {text="Waiting", tone="warning", icon="mono-clock"},
    {text="Optional", tone="info", variant="outline"},
}, {width=320, gap=6, rowGap=6})
line:SetPoint("TOPLEFT", 0, -56)
inbox:SetCount(146)
line:SetItem(2, {text="Full", tone="neutral"})
```

## 单个徽章 · Single badge

| API | 行为 · Behavior |
| --- | --- |
| `C.Badge(parent, text, options)` | 字符串默认 `neutral / soft`，数字默认 `brand / solid`。A numeric argument starts a counter. Use a string for literal digits. |
| `:SetTone(tone[, variant])` | 省略外观时保留当前值。Tones are `neutral`, `brand`, `success`, `warning`, `danger`, `info`, `violet` and `cyan`. Variants are `soft`, `solid` and `outline`. |
| `:SetCount(n)` | 非负整数，默认隐藏 0，超过上限显示 `99+`。`showZero=true` keeps zero visible. `max` is a positive integer, default 99. |
| `:SetText(text)` | 回到普通文字模式，保留配色。Leaves count mode while keeping the selected tone. |
| `:SetIcon(name)` | `mono-` 图标跟随文字染色，彩色图标原样展示。Pass `nil` to remove. Supply an atlas sprite name. |
| `:AttachTo(anchor, point, x, y)` | 徽章中心对齐目标锚点。Defaults to the parent's top right. Coordinates are offsets. Use `SetPoint` for inline placement. |
| `:Release()` | 结束绑定并隐藏。Final disposal removes color and layout bindings. |

`width` 设定固定宽度，`maxWidth` 限制自动宽度。`height`、`font`、`radius`、`inset`、`iconSize` 和 `iconGap` 可调尺寸。`background`、`color` 与 `classes` 可覆盖色调。构造时用 `liveColors=true` 才订阅即时颜色变更。

Choose fixed `width` or bound automatic sizing with `maxWidth`. Size options accept compatible tokens. Explicit `background` and `color` override the tone. Fixed `classes` take precedence. Subscribe to live colors at context creation when needed.

## 一排徽章 · Wrapping groups

`C.BadgeGroup(parent, items, options)` 接受文字、数字或 `{text, tone, icon, variant}`。组内数字按文字显示。`width` 是容器宽，`maxWidth` 是单项上限，`height` 是单行高度。`gap`、`rowGap` 控制间距。`SetItems(items)` 返回发生变化的项数，`SetItem(i, item)` 只改已有位置，宽度变化才重新排版。`Clear()` 留下控件以便复用，空组高度为 1。永久移除调用 `Release()`。

Group numbers display literally. The group wraps to `width`, limits each label to `maxWidth` and derives total height from the rows. `SetItems` reports the number of changes. `SetItem` accepts a one-based existing index and reflows only on a width change. `Clear` preserves the pool at height 1. Use `Release` for final disposal.

[示例画面 · Gallery](emulator.md) · [源码 · Source](../Runtime/Widgets/Badges.lua) · [回归 · Tests](../tests/badges.lua)
