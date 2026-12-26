# 轮廓与发光 · Edge feedback

用 `ui.C.Glow(host, options)` 装饰已有的普通 Frame。同一 Context、宿主和键返回同一活动句柄。不同键可并存。素材是可染色的通用光效，插件自己提供图标和触发条件。

Attach to an ordinary frame. Repeating the same context, host and key updates the existing handle. Distinct keys coexist. Supply the icon and trigger in the consumer.

```lua
local addon, ns = ...
local ui = ns.LycheeUI:CreateContext({addon=addon})
local button = ui.C.Button(UIParent, "Join", 192)
button:SetPoint("CENTER")
local guide = ui.C.Glow(button, {key="hint", preset="orbit", shape="capsule"})
local flash = ui.C.Glow(button, {key="ready", preset="proc", shape="capsule"})
function ns.OnReady()
    guide:Stop()
    flash:Trigger()
end
function ns.OnWaiting()
    flash:Stop()
    guide:Play()
end
function ns.Dispose()
    ui:ReleaseGlows(button)
end
```

| 预设 · Preset | 用途和表现 · Purpose and motion |
| --- | --- |
| `halo`, `button` | 柔光。持续生效，边缘轻呼吸。A soft rim for an ongoing effect. |
| `orbit`, `autocast` | 追光。适合等待、引导、读条。Traveling accents for an active channel or queue. |
| `bloom`, `proc` | 绽放。轮廓向外扩张并淡出。An expanding pulse. `proc` plays once. |
| `ant`, `pixel` | 流动虚线、细像素边。Moving dashes or a narrow pixel edge. |

## 形状与参数 · Shapes and options

- `shape` 支持 `auto`、`square`、`rect`、`rounded`、`capsule`、`circle`、`ring`、`bar`、`icon`。圆形需要正方形宿主。仅提供通用轮廓。Use a square host for circles. Arbitrary `path`, `edge` and `mask` options are rejected. There is no custom-shape sheet.
- `color` 可传 Token 或 0 至 1 的 RGB(A)。`width` 或 `size` 控制宽度，`radius` 控制圆角，`offset` 调距离，`side` 取 `inner`、`center` 或 `outer`。`intensity` 范围 0 至 1。`level` 是相对层级。`blend` accepts `BLEND` or `ADD`. The default color is `glowColor`.
- `duration` 为正秒数。`speed` 默认由主题决定，0 表示静态。`static=true` 或减少动效偏好可关闭动态播放。`once=true` makes any preset a single pulse. A static one-shot needs a cancellable timer to expire and closes immediately if it is unavailable.
- `key` 是固定字符串，默认 `default`。`overlay` 传允许附着的独立普通装饰层。库拒绝直接附着到受保护框体。Use a permitted unprotected overlay and manage its placement in the host. Release before changing the overlay.

## 生命周期 · Lifetime

1. `:Update(options)` 传完整参数，省略字段回到默认。相同且正在播放时不重启。`:Trigger()` 从头播放，`:Play()` 恢复已停效果，`:Stop()` 保留绑定。`:Refresh()` 重算尺寸。`:IsPlaying()` 只报告原生动画正在播放。Send the complete option set. A static visible glow is not a running animation.
2. `:Release()` 解除单个效果，`ui:ReleaseGlows(host)` 解除该宿主的全部键。旧句柄不能操作复用层。频繁开关用 `Stop` 和 `Play`。Use `Stop` and `Play` for frequent toggles. Release when the binding ends. Native layers are pooled per context and retain up to 100 spare Lua states.
3. `slot:SetGlow("proc")` 表示绑定，重复刷新条目不会重播已经结束的单次效果。新的触发事件用 `slot:TriggerGlow()`。`slot:ClearGlow()` stops it. `:Release()` detaches it. See [layers](layers.md).

常规播放没有每实例 Lua 逐帧脚本。客户端支持时使用原生动画、旋转、翻页图集和贴图位移。能力不足时使用柔光或静态轮廓。隐藏暂停显示，重新显示恢复仍有效的绑定。实际 GPU 成本随面积、叠加和客户端变化。

Steady playback uses native animation groups, rotation, flipbooks and texture translation when available. Unsupported paths use a simpler rim or a static fallback. Hidden layers stop. Visible active bindings resume. Check overdraw on the target client. [实测 · Measurements](performance-final.md) · [画面 · Gallery](emulator.md) · [测试 · Tests](../tests/glow.lua)
