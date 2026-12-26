# 设置与反馈 / Settings and feedback

## 示例 / Example

把两段代码放在同一个插件文件里。拖动条目可跨组移动，调整颜色可实时预览。
Use both blocks in one addon file. Drag rows between groups and adjust the color to preview it on the bar.

```lua
local _, ns = ...
local ui = ns.LycheeUI:CreateContext()
local C, parent = ui.C, ui.parent
local notices = C.NotificationQueue(parent, {capacity = 4, duration = 3})
notices:SetPoint("TOP", 0, -24)

local choices = C.MultiSelect(parent, {
	{value = "pins", label = "标记 / Pins", selected = true},
	{value = "notes", label = "笔记 / Notes", keywords = "memo"},
}, {
	placeholder = "选择 / Select", search = "搜索 / Search", empty = "没有结果 / No results",
	onChange = function(key, checked, picker)
		local names = table.concat(picker:GetValues(), ", ")
		notices:Push(names ~= "" and names or "无 / None", "selection")
	end,
})
choices:SetPoint("TOPLEFT", 24, -72)

local icons = C.IconPicker(parent, {
	{value = 1, label = "收藏 / Star", sprite = "favorite-on"},
	{value = 2, label = "地图 / Map", sprite = "map"},
}, {value = 1})
icons:SetPoint("TOPLEFT", choices, "BOTTOMLEFT", 0, -8)

local keys = C.KeyRecorder(parent, {
	prompt = "请按键 / Press a key",
	onChange = function(key) notices:Push(key or "已清除 / Cleared", "key") end,
})
keys:SetPoint("TOPLEFT", icons, "BOTTOMLEFT", 0, -8)

local order = C.ReorderList(parent, {
	{value = "a", label = "常用 / Favorites", items = {
		{value = "one", label = "第一项 / First"},
		{value = "two", label = "第二项 / Second"},
	}},
	{value = "b", label = "其他 / Other"},
}, {onMove = function(key, group, index)
	notices:Push(key .. " → " .. group .. " " .. index, "order")
end})
order:SetPoint("TOPLEFT", keys, "BOTTOMLEFT", 0, -8)
```

```lua
local bar = C.ProgressBar(parent, {value = 0.7, width = "viewportWidth"})
bar:SetPoint("TOPLEFT", choices, "TOPRIGHT", 24, 0)
local color = C.ColorPicker(parent, {
	value = "primary", onChange = function(rgba) bar:SetColor(rgba) end,
})
color:SetPoint("TOPLEFT", bar, "BOTTOMLEFT", 0, -8)
local gradient = C.GradientPicker(parent, {from = "primary", to = "blue"})
gradient:SetPoint("TOPLEFT", color, "BOTTOMLEFT", 0, -12)

local popup
local button = C.Button(parent, "工具 / Tools", 144, function() popup:Toggle() end)
button:SetPoint("TOPLEFT", order, "BOTTOMLEFT", 0, -C.Snap(9, 8, 2))
popup = C.Popover(button, {width = 176, height = 176})
local tools = {}
for i, name in ipairs({"find", "edit", "save", "reset"}) do
	tools[i] = C.IconButton(popup.content, name, 36, function()
		notices:Push(name, "tool")
		popup:Close()
	end)
end
C.RadialLayout(popup.content, tools, {radius = 54})
```

## 接口 / Reference

`C` 是 `ui.C`。控件使用普通父框体，尺寸接受数字或主题标记。程序调用设置方法不触发用户回调。永久停用时调用 `:Release()`，自建的弹层内容由宿主清理。

Use `ui.C` with ordinary frames. Dimensions accept numbers or theme tokens. Setters are silent. Call `:Release()` when done. The host owns custom popover content.

| 控件 / Control | 参数和行为 / Options and behavior |
| --- | --- |
| `Popover(anchor, options)` | `width`, `height`, `padding`, `gap`, `side="below"/"above"`, `align="auto"/"left"/"right"`, `dismissOutside=true`, `onClose(frame)`. 在 `.content` 放置内容。自动翻边，锚点移动后可重算。 Add children to `.content`. It flips at edges. Use `:Open()`, `:Close()`, `:Toggle()`, or `:Reposition()`. |
| `NotificationQueue(parent, options)` | `:Push(text, key?, seconds?)`, `:Dismiss(key?)`, `:Count()`, `:Clear()`. 同键替换，满时淘汰最早一条。 Replace matching keys and evict the oldest at `capacity` (1 to 256, default 8). One notice is visible. `duration=4` seconds, `0` stays until dismissed. `pauseOnHover=true`. 隐藏时暂停。 Hidden queues pause. |
| `MultiSelect(parent, items, options)` | 每项的 `value` 唯一且非假，可传 `label`, `keywords`, `selected`, `disabled`. Use unique truthy values. `rows=6`, `placeholder`, `search`, `empty`, `onChange(key, checked, picker)`. `:SetItems(items)` resets selection. `:SetValue(key, checked)`, `:IsSelected(key)`, `:GetValues()` in source order. 方向键移动，回车选择，Esc 关闭。 Arrows move, Enter toggles, Escape closes. |
| `IconPicker(parent, items, options)` | 单选，每项增加 `sprite` 或 `texture`。 Single choice with a registered sprite or texture per item. Use the same search options. `value` sets the initial key. `:SetValue(key)` selects, `:SetValue(nil)` clears. Read `.value`. |
| `ColorWheel(parent, options)` | `size`, `value`, `onChange(rgba, wheel)`, `onInput(r,g,b,a,wheel)`. `:SetHSV(h,s,v,a?)`, `:GetHSV()`, `:GetValue()`, `:SetValue(color)`, `:Stop()`. 色相用度数，其余通道为 0 到 1。 Hue wraps in degrees. Remaining channels use 0 to 1. |
| `ColorPicker(parent, options)` | `value` 为颜色标记或 0 到 1 的 RGBA 数组。 Use a token or normalized RGBA array. `alpha=false` hides opacity. `:SetValue(color)`, `:GetValue()`, `onChange(rgba, picker)`. 输入六位或八位十六进制后按回车。 Press Enter to commit RGB or RGBA hex. Escape restores the previous value. |
| `GradientPicker(parent, options)` | `from`, `to`, `axis="HORIZONTAL"/"VERTICAL"`, `alpha`, `first`, `last`, `swap`. `:SetValue(from, to, axis?)`, `:GetValue()`, `:SelectEnd(index)` with index 1 or 2, `onChange(from, to, axis, picker)`. `:Sample(t)` 返回四个颜色分量。 Returns four channels at fraction `t`. |
| `KeyRecorder(parent, options)` | `value`, `placeholder`, `prompt`, `onChange(chord, recorder)`. `:Start()`, `:Cancel()`, `:IsRecording()`, `:GetValue()`, `:SetValue(chord)`. Esc 取消，退格或删除键清除。 Escape cancels. Backspace or Delete clears. Returns a string such as `CTRL-SHIFT-K` or nil. 不绑定按键。 No game bindings. |
| `ReorderList(parent, groups, options)` | `height`, `rowHeight`, `onMove(key, group, index, oldGroup, oldIndex, list)`. 组内或跨组移动，条目键全局唯一。 Drag or use arrows. Item keys are unique across groups. `:Move(key, group, index)` uses the final one-based position. `:GetPosition(key)`, `:GetItems()`, `:SetItems(groups)`, `:CancelDrag()`. |
| `Snap(value, step, tolerance?, origin?)` | 在容差内吸附到最近格点。 Snaps within tolerance, which defaults to half a step. |
| `RadialLayout(parent, children, options)` | 重设直接子项锚点。 Resets direct child anchors. `radius` defaults to fit. `start=0` degrees at the top, `sweep=360`, `clockwise=true`. 容器改变后可再次调用。 Call again after resizing. |

## 取色盘 · Wheel and channels

默认在支持指针定位的客户端展示色相饱和度盘。拖动圆盘选择颜色，右侧调亮度和透明度。切换按钮或 `picker:SetMode("channels")` 改为独立通道，再用 `picker:SetMode("wheel")` 切回，颜色不变。尺寸紧张时可单独使用 `ColorWheel`。渐变编辑器的两个端点共用一个选色器。两种编辑器的构造参数均支持 `mode="channels"`。缺少指针能力时，默认显示通道控件。

The default hue and saturation wheel uses the pointer when available. Adjust brightness and opacity beside it. Use the switch or `:SetMode("channels")` on a color picker to enter individual channels. Switch back with `:SetMode("wheel")` while retaining the color. The gradient editor reuses one picker for both stops. Both editors accept a starting `mode`. Clients without pointer coordinates default to channels.

高频预览用 `onInput(r,g,b,a,picker)`，渐变对应 `onInput(r1,g1,b1,a1,r2,g2,b2,a2,axis,picker)`。`onChange` 提供可独立保存的颜色副本。避免为一次预览同时注册两种回调。拖动结束、隐藏和释放都会停止指针采样。调色只改控件值，应用到主题由插件决定。

Use `onInput` for scalar previews and `onChange` for independent color copies. Register one path per operation. Releasing the pointer, hiding the widget or disposing of it stops sampling. The host decides whether and when to apply the result to a theme.

## 验证 / Verification

在库目录执行以下命令。Run from the library root. Check both modes and the gradient endpoints in [Lychee Emulator](emulator.md).

```sh
lua tests/settings.lua . docs/settings.md
lua tests/color_wheel.lua
```
