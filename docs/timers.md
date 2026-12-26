# 倒计时与事件轴 · Timers and event timelines

完整加载 [embeds.xml](../embeds.xml) 后使用。组件只接收宿主提供的普通数据。游戏事件、受限值和技能查询由宿主处理。

Load the complete embedded library. Supply ordinary public values. The host owns game events, restricted data and ability lookups.

## 一组事件，多种显示 · One set, several views

两项技能同时到期，在竖轴上分列显示。校时后，条、环和轴会一起变化。

Two abilities share a deadline and occupy separate lanes. Syncing one event updates its bar, ring, and timeline together.

```lua
local ui = LycheeUI2:CreateContext()
local timers = ui:CreateTimerSet()
local stack = ui.C.TimerStack(UIParent, { timers = timers, capacity = 5, up = true })
stack:SetPoint("BOTTOM", UIParent, "CENTER", -180, 0)
local axis = ui.C.EventTimeline(UIParent, { timers = timers, vertical = true, lanes = 2 })
axis:SetPoint("LEFT", stack, "RIGHT", 16, 0)
local ring = ui.C.TimerRing(UIParent, { timers = timers, id = "wave", precision = 1 })
ring:SetPoint("TOP", stack, "BOTTOM", 0, -8)

local finish = ui.Client:Now() + 15
timers:Start("wave", { name = "潮汐", group = "A", icon = "timer", duration = 15, finish = finish })
timers:Start("wind", { name = "Wind", group = "B", icon = "clock", duration = 15, finish = finish })

-- 在宿主事件中调用。 Call these from host events.
local function adjust()
	timers:Pause("wave")
	timers:Sync("wave", 6)
	timers:Resume("wave")
	timers:Cancel("wind")
end
local function dispose()
	timers:Clear()
	stack:Release()
	axis:Release()
	ring:Release()
end
```

## 独立组件 · Standalone views

每个组件默认拥有自己的事件。已有图标可以直接挂冷却层。下例的冷却持续 10 秒。

Each view owns a private set by default. Attach a cooldown to an existing icon. This example lasts 10 seconds.

```lua
local ui = LycheeUI2:CreateContext()
local bar = ui.C.TimerBar(UIParent, { vertical = true, reverse = true })
bar:SetPoint("CENTER", -120, 0)
bar:Start({ name = "准备", icon = "timer", duration = 10 })
local icon = ui.C.TimerIcon(UIParent, { icon = "clock" })
icon:SetPoint("CENTER")
icon:Start({ duration = 10 })
local slot = ui.C.IconSlot(UIParent, "timer")
slot:SetPoint("CENTER", 80, 0)
local overlay = ui.C.CooldownOverlay(slot, { showTime = false })
overlay:SetCooldown(ui.Client:Now(), 20, 2)
local function dispose()
	overlay:Clear()
	overlay:Release()
	slot:Hide()
	icon:Release()
	bar:Release()
end
```

## 操作 · Controls

所有时间以秒为单位。时间戳与 `ui.Client:Now()` 使用同一时钟。单项视图调用下表方法时省略 `id`。列表、事件轴和 `ui:CreateTimerSet()` 返回的对象使用完整签名。

Times are seconds. Use the clock returned by `ui.Client:Now()` for timestamps. Omit `id` on single views. Stacks, timelines, and the object returned by `ui:CreateTimerSet()` use the full signatures.

| 方法 · Method | 行为 · Behavior |
| --- | --- |
| `Start(id, spec)` | 用字符串或有限数字作为键。同键替换，旧回调失效。 / A string or finite number identifies an event. Replacement discards the old callback. |
| `Remaining(id)` | 返回剩余秒数、暂停标记、总时长。不存在时返回空。 / Returns seconds left, paused flag, and duration. A missing event returns no values. |
| `Pause(id)`, `Resume(id)` | 暂停时冻结剩余秒数。重复操作返回 `false`。 / Pause freezes the remaining time. Repeating either operation returns `false`. |
| `Sync(id, remaining[, duration])` | 修正剩余秒数，可选新总时长。保持暂停状态。零表示到期。 / Corrects time left and optionally duration. Preserves pause. Zero expires the event. |
| `Cancel(id)`, `Clear()` | 取消不触发到期。单项视图只清自己的键，多项视图清整组。 / Cancellation skips expiry. Clear affects one key on a single view or the entire set on a multi-event view. |
| `view:Release()` | 永久解绑并隐藏。共享组保留数据。要复用视图，使用 `Clear()` 后重新启动。 / Detaches and hides permanently. Explicitly shared sets retain their data. Use `Clear()` and start again to reuse a view. |
| `SetCooldown(start, duration[, rate])` | 仅图标与覆盖层支持。有效时长为 `duration / rate`，默认速率为 1，时长为零时清除。 / Icons and overlays accept a positive rate, default 1. Elapsed duration is `duration / rate`. Zero duration clears. |

`spec` 支持 `{duration}`、`{start, duration}`、`{finish, duration}` 或 `{start, finish}`。单独给出正时长时立即开始。可选 `name`、`group`、`icon`、`color` 和 `onExpire(id, timers)`。条和轴以 `[group] name` 显示名称。图标可以是 LycheeUI 精灵名、文件路径或文件 ID。

Use a positive `duration` alone to start now, or supply two of `start`, `finish`, and `duration`. Optional fields are `name`, `group`, `icon`, `color`, and `onExpire(id, timers)`. Bars and timelines show `[group] name`. Icons accept LycheeUI sprite names, file paths, or file IDs.

到期回调在移除该键后执行一次，可以在回调内重新启动同键。隐藏不暂停时间。某个键没有可见视图时停止调度，再次显示时补算到期。列表或轴可见时，超出容量或时间窗口的项仍会到期。

Expiry removes the key before calling its handler once. The handler can restart the same key. Hiding preserves deadlines. An event without a visible view sleeps until shown. A visible stack or timeline still expires events outside its capacity or time window.

## 批量更新 · Batches

同一波技能到来时，用 `timers:Batch(fn, ...)` 合并唤醒、排序与绘制。跨组用 `ui:BatchTimers(fn, ...)`。回调的第一个参数是接收者，后面是传入的参数。支持嵌套，最外层退出时刷新。发生错误仍会清理批处理状态，已写入的数据会保留。

Use `timers:Batch(fn, ...)` within one set, or `ui:BatchTimers(fn, ...)` across sets. The callback receives the set or context first, followed by the extra arguments. The outermost batch flushes pending work, including on errors. Accepted mutations remain in effect.

```lua
timers:Batch(function(set, entries)
    for i=1,#entries do
        local item = entries[i]
        set:Start(item.id, item)
    end
end, {
    {id="first", duration=12, name="First"},
    {id="second", duration=18, name="Second"},
})
```

每个视图都有自己的下一次刷新时间。需要平滑移动的条不会强迫整秒文本按同一频率刷新。Each view tracks its next paint. Animated bars and whole-second labels can share events at different refresh rates. [回归 · Tests](../tests/timer_batch.lua)

## 组件选项 · View options

`ui.C.<name>(parent, options)` 接受普通父框架。使用同一上下文创建的 `timers` 共享事件。单项视图的 `id` 默认为 `"timer"`。尺寸和颜色接受主题令牌。颜色也接受 RGBA 表。

Pass a frame and optional settings to `ui.C.<name>(parent, options)`. Share `timers` only within one context. Single views default to `id = "timer"`. Dimensions and colors accept theme tokens. Colors also accept RGBA tables.

| 组件 · View | 选项与默认值 · Options and defaults |
| --- | --- |
| `TimerBar` | `width="tooltipWidth"`, `height="compactHeight"`. 竖条 `vertical=true` 默认宽高为 `"ringSize"` × `"progressWidth"`，`reverse=true` 反向填充。 / Vertical bars default to `"ringSize"` × `"progressWidth"`. Use `reverse=true` to flip the fill. |
| `TimerRing` | `size="ringSize"`, `round=true`. 使用现有圆环图集。 / Uses the built-in arc sheet. |
| `TimerIcon` | `size="imageSize"`. 事件未提供图标时使用 `icon`。 / The view uses `icon` when the event omits it. |
| `CooldownOverlay` | 铺满父框架，不替换其脚本。 / Covers the parent and preserves its scripts. |
| `TimerStack` | `width="tooltipWidth"`, `capacity=8`, `rowHeight="compactHeight"`, `gap="stepGap"`. 默认向下，`up=true` 向上，`reverse=true` 反转横条填充。 / Grows down. Use `up=true` to grow up and `reverse=true` to flip the horizontal fills. |
| `EventTimeline` | `window=30`, `lanes=2`, `capacity=64`, `gap="stepGap"`. 横轴 · Horizontal · `width="breakSm"`, `height="feedbackHeight"`, `itemSize="progressWidth"`. 竖轴 · Vertical · `vertical=true`, `width="viewportWidth"`, `height="viewportWidth"`, `itemSize="compactHeight"`. |

1. `showTime=true`，`font="caption"`，`precision=0`。小数位可选 0、1、2，向上取整。`animate=false` 或减少动态效果会关闭额外的插值更新。 / Digits round up at 0, 1, or 2 decimal places. Disable animation or use reduced motion to skip intermediate movement.
2. `color="primary"` 用于条、环和轴标记。`track="track"`，图标和覆盖层的后备遮罩使用 `"floatingSurface"`。`imminent=5`，`warning="warning"`。 / Bars, rings, and timeline markers use the event color or the view color. The warning color takes over in the final five seconds.
3. 图标与覆盖层默认 `native=true`。客户端缺少原生冷却、手动暂停或设置 `native=false` 时，改用高度随剩余时间变化的遮罩。 / Icons and overlays use a native sweep where available. Pausing, disabling native support, or missing support selects a shrinking shade.
4. 条和轴按剩余时间排序。同刻运行的事件按启动顺序排列。轴从左侧或底部的零点倒数，`reverse=true` 调换两端。`itemSize` 是沿时间方向的卡片长度。 / Both views sort by time left. Running ties retain insertion order. The timeline counts toward the left or bottom. Reverse exchanges the ends. Cards occupy `itemSize` along the time axis.
5. `capacity` 和 `lanes` 范围为 1 至 256。时间轴优先放置较早事件，重叠时换道。`view.count` 为显示项数，`view.overflow` 为容量或碰撞挤掉的窗口内项数。 / Capacity and lane counts range from 1 to 256. Earlier events get lanes first. Read `view.count` for visible rows and `view.overflow` for in-window items omitted for space.

旧的 `ui.C.Timeline` 继续显示静态区间。每个上下文只安排一次最近的唤醒。没有 `C_Timer.NewTimer` 时共用一个可停止的驱动。 / `ui.C.Timeline` still displays static intervals. Each context arms only its next wake, with one stoppable driver when `C_Timer.NewTimer` is unavailable.

## 时间推进和回退 · Timing and fallback

支持时，普通计时条用原生缩放和平移，事件时间轴用原生平移。文本、到期和业务状态按下次变化时间更新。快速更新共享计时驱动，稀疏任务按下次到期唤醒。隐藏后恢复时按当前时间刷新。显式暂停才冻结逻辑进度。用 `native=false` 单独测试 Lua 回退。自定义轨道和填充见[材质表](materials.md)。

Native scale and translation can advance timer bars and timeline markers. Deadlines still drive labels, expiration and state changes. Hidden views catch up on resume. Explicit pauses freeze progression. Set `native=false` to exercise the per-view fallback. See [materials](materials.md) and [native regression tests](../tests/native_timer.lua).
