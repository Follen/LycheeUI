# 输入框兼容与性能 · Input events

LycheeUI 2.0.1 · Build 20105　|　[中文接入](agent-guide.md) · [English guide](agent-guide.en.md) · [API](../API.md)

## 插件作者怎么用

1. 恢复上次搜索时，用 `search:SetValue(saved)`。清空但不搜索，用 `search:SetValue("")`。方法返回时占位文字和清空按钮已经同步。需要同时重算列表时，由插件显式调用自己的筛选函数。
2. 筛选逻辑放进搜索框的 `onChange(text, shell, userInput)`。用户输入新文本时收到一次通知。点击清空收到一次空字符串，`userInput` 为 `false`。值没有变化时不会重复筛选。原来直接写 `search.box:SetText(text)` 或 `ctx:SetText(search.box, text)` 的代码仍会在值变化时收到通知。
3. 普通输入框和数字框也可以用 `:SetValue(text)` 静默回填。校验框用外层的 `:SetValue(text)` 重置已提交值、脏标记和错误。取色盘用自己的 `:SetValue(color)`。框架按实际写入结果同步，包含原生长度限制导致的截断。
4. 升级时整体替换库，重新加载界面。删除插件为搜索框补写的按钮显隐、手工派发事件或轮询逻辑。原生 `HookScript` 仍照客户端自身的规则触发，插件需要稳定的搜索通知时使用组件回调。
5. 借给 `C.NativeInput` 的游戏输入框仍由原拥有者管理，库不会替换它的写入方法。已经由旧版库创建的 Context 保留旧行为。混装时先加载新版再创建 Context 即可使用修复。

## How to use it

Use `search:SetValue(saved)` for a silent fill and `search:SetValue("")` for a silent reset. The placeholder and clear button are correct when the method returns. Call your filter explicitly if restoring saved data should also rebuild the list. Use the search callback for edits. Clicking Clear delivers one empty query with `userInput=false`. Direct `search.box:SetText(text)` and `ctx:SetText(search.box, text)` notify once for a changed value.

Edit and Number also support silent fills. Use the outer setter on ValidatedInput or ColorPicker to reset the entire control. The library reads back the accepted text after native length limits. Native hooks keep the client's timing. Borrowed game inputs keep their own methods. Replace the complete library and reload the interface to recreate old contexts. Remove per-addon polling and manual event replay.

## 框架的处理方式

[Client Gate](../Runtime/Core/ClientGate.lua) 只给有占位文字或内部监听器的自有输入框安装一次事件处理和实例写入方法。写入完成时立即回读，迟到的同值事件直接返回。释放时移除关联。没有额外的逐帧任务、计时器或全局钩子。只有占位文字的多行框只记录是否为空。

[Lua 回归](../tests/input_events.lua)覆盖同步、延迟、缺失、只有 `OnTextSet` 和重复通知。它还检查清空后再次输入同一个词、回调内回填、输入截断、写入抛错、借用、释放、校验、取色盘和菜单重开。该测试可以给定任意已解压的 2.0.1 运行库目录。

## 复现的问题 · Behavior

在 12.1.7 模拟器（71586，Interface 120107）中，写入 `preset` 的当下，两版输入框都已经读得到文字。2.0.0 仍显示占位文字，清空按钮隐藏。延迟事件到达后，界面恢复，同时多执行了一次筛选。2.0.1 在写入返回前就同步了界面，延迟事件到达后仍为零次筛选。

[模拟器记录](experiments/20105/input-emulator.json)中，动态与静态包的回填、清空、键盘输入、再次清空、连续写入和直接写入逐项一致。清空后画面与空框逐字节一致。设置长度限制后，对照的是同环境的原生输入框。此处原生程序赋值保留了四个字符，Lua 用例另外覆盖截断到三个字符的情况。

正式服、无限服等八个 Interface 及未知版本各使用五种事件顺序运行同一组搜索框测试。它们是模拟客户端标识的 Lua 用例。实际画面来自正式服模拟器，其他客户端、输入法和游戏内战斗环境仍需实机验证。

The retail emulator delivered a late event for a programmatic fill. Build 20104 fired one unwanted query. Build 20105 updated both affordances immediately and fired none. Dynamic and static builds agreed on all captured states. Interface identifiers were simulated separately from event ordering. The run does not measure live clients, IMEs or in-game frame rates.

## 运行开销 · Performance

### 模拟器 · Retail emulator

[进程实测](experiments/20105/input-native.csv)使用同一个回放脚本，在独立模拟器进程中交替运行两版各五轮。16 个可见搜索框同时工作。每轮先连续 4,000 帧切换文字，再连续 10,000 帧重复写入同值，最后再切换 4,000 帧。表内为五轮进程 CPU 毫秒总和，包含模拟器驱动、事件与帧处理。业务回调仅做计数。

| 构建 | 64 万次变值 | 80 万次同值 | 合计 | 多余搜索 |
| --- | ---: | ---: | ---: | ---: |
| 20104 | 3812.5 | 484.375 | 4296.875 | 640000 |
| 20105 | 3406.25 | 593.75 | 4000 | 0 |

变值回填省去了多余搜索。每个进程在预热、三段操作及两次回收后测得的 Lua 堆保持稳定，旧版约 3,615.6 KiB，新版约 3,608.8 KiB。记录的是整个模拟器中的 Lua 堆。两个版本都没有活跃动画任务。

独立进程中，同值回填的 CPU 较高。[同进程复测](experiments/20105/input-same.csv)将两个版本的赋值方法轮换装在同一批控件上，各跑 10 轮、1,152 万次同值回填。累计 CPU 为 6,437.5 与 6,562.5 毫秒，平均每次相差约 0.011 微秒。总差额 125 毫秒中有 109.375 毫秒来自一对样本。两版都未写入文本或触发搜索。这里保留一次原生读取，确保能看到尚未送达事件的用户输入。

Five alternating pairs of emulator sessions used 16 visible search boxes. The table shows process CPU in milliseconds for changed fills, equal fills and both combined, followed by unwanted search calls. The callback only counted queries. Each process kept a stable Lua heap after warm-up and collection. These figures include emulator work.

The equal-value case used more CPU in separate sessions. A second test swapped the two setters on the same controls in a single process. Across 11.52 million calls per setter the patch cost about 0.011 additional microseconds per call. One pair accounted for 109.375 ms of the 125 ms total difference. Both setters performed zero writes and sent zero notifications. Reading actual text protects pending user edits.

### 离线 Lua · Lua fixtures

[逐轮计时](experiments/20105/input-events.csv)使用 Windows、Lua 5.1、相同的同步事件桩和两个独立加载环境。每项 9 轮，交替先后，先预热。表中次数为每版总量。耗时是高精度时钟测到的各轮单次耗时中位数。CPU 是 Windows 进程累计 CPU 时间除以总次数，含 Lua 桩。各列单位均为微秒。小差异受进程计时粒度和负载影响。

| 操作 | 每版次数 | 2.0.0 耗时 | 2.0.1 耗时 | 2.0.0 CPU | 2.0.1 CPU |
| --- | ---: | ---: | ---: | ---: | ---: |
| 输入非空文字 | 1440000 | 0.799 | 0.345 | 0.705 | 0.347 |
| 静默回填 | 1440000 | 0.909 | 0.684 | 0.890 | 0.673 |
| 同值回填 | 7200000 | 0.116 | 0.120 | 0.104 | 0.119 |
| 直接写入 | 1440000 | 1.060 | 0.537 | 0.987 | 0.553 |
| 输入并点击清空 | 450000 | 6.384 | 6.358 | 6.285 | 6.354 |
| 实时校验 | 1440000 | 0.960 | 0.627 | 0.955 | 0.608 |
| 校验框回填 | 1440000 | 0.961 | 0.964 | 0.933 | 0.955 |
| 更换颜色 | 216000 | 24.271 | 22.631 | 23.220 | 22.208 |
| 普通标签更新 | 2700000 | 0.584 | 0.502 | 0.561 | 0.469 |
| 普通标签同值 | 7200000 | 0.125 | 0.112 | 0.122 | 0.111 |

1. [独立调用计数](experiments/20105/input-calls.csv)中，一万次非空文字切换的读数从两万次降到一万次，占位文字和清空按钮合计显隐写入从两万次降到零。输入变为空或从空变为有值时仍会刷新。重复回填相同值保留一次读取，避免客户端文字已变、事件尚未送达时错误跳过写入。同值回填、清空组合与校验框回填的进程 CPU 略高。
2. 计时区间暂停垃圾回收，十项操作均未创建额外的 UI 桩对象。两次完整回收后，所有轮次测得的保留堆增量都为 0.000 KiB。临时分配仍然存在。更换颜色每轮 24,000 次的堆增长两版均为 44,250.682 KiB，包含取色盘绘制桩。
3. 创建 128 个带回调的搜索框，保留堆从 3,778.5 降到 3,716.5 KiB，均为 1,792 个桩对象。不带回调时分别约 3,645.9 与 3,583.9 KiB。每种创建操作只取一次堆样本，不据此推断创建速度。

Nine alternating rounds in two Lua 5.1 environments with synchronous test doubles. Columns give operations per build, median wall time and average process CPU per operation in microseconds. The input, silent fill and validation paths improved. Equal fills, typing followed by Clear and form resets used slightly more process CPU. Hot loops created no new UI test objects. Two full collections left no measurable heap growth. Temporary allocations, notably in the color control fixture, remain visible in the raw CSV.

## 复现 · Reproduce

从仓库根目录运行。将 2.0.0 独立包解压到 `dist/before-20104/`。计时使用 Windows、Lua 5.1 和 Alien。模拟器回放使用 LycheeDev。原始 CSV 输出到标准输出。

```powershell
lua tests/input_events.lua
lua docs/experiments/input-calls.lua dist/before-20104/LycheeUI
lua docs/experiments/input-calls.lua .
lua docs/experiments/input-events.lua dist/before-20104/LycheeUI . 9 1
node docs/experiments/input-events.mjs
node docs/experiments/input-native.mjs
node docs/experiments/input-same.mjs
```

Run from the repository root with the extracted 2.0.0 standalone package under `dist/before-20104/`. The benchmark uses Lua 5.1, Alien and Windows process timers. The replay uses LycheeDev. The timing script writes CSV to stdout.
