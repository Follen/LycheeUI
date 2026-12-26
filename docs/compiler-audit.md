# 编译器、SDK 和接入验收 · Compiler and integration audit

LycheeUI 2.0.1 · Build 20105

[2.0.1 输入框回归与性能 / Input event tests and measurements](input-events.md) · [2.0.1 安装包验收记录 / Package checks](experiments/20105/packages-final.json)

2.0.1 的独立包、嵌入包和两种编译模式的示例解压后均通过五种事件用例。七个旧版分别验证了两种加载顺序。八个 Interface 做了静态检查，画面对照使用 12.1.7 模拟器。下面的编译器基准保留 **2.0.0 · Build 20104** 的原始测量。

All four unpacked runtime variants passed five input event cases. Seven older builds passed in both load orders. Eight interface targets received static checks. Rendering was tested on the 12.1.7 emulator. The compiler benchmarks below compare builds 20103 and 20104.

[使用编译器](compiler.md) · [API 索引](api-index.md) · [中文接入](agent-guide.md) · [English guide](agent-guide.en.md) · [上次测量 20103](performance-final.md)

**结论**　小插件先用 `auto`。这个版本改善了大量不同尺寸的样式反复换绑时的 CPU 和内存开销。样式较少时，普通 Lua 仍然可用。一个含 3 个静态键的小插件在 `auto` 下保留原始样式，大样本的 `auto` 与 `static` 包逐字节相同。请根据自己的页面测量。

**Recommendation**　Start with `auto`. A three-key addon kept runtime styles. The large fixture emitted the same bytes in `auto` and `static`. The gains below apply to repeated styling of one widget, with fixed input and interactions. They do not predict frame rate in World of Warcraft.

## 选择交付物 · Which ZIP to use

| 文件 / Archive | 用途 / Use |
| --- | --- |
| `LycheeUI-2.0.1-sdk.zip` | 解压到开发目录。`LycheeUI-SDK/tools/build.mjs` 编译样式、私有材质和插件包。Includes tools, tests, examples and offline manuals. |
| `lycheeui-addon-2.0.1.zip` | 与 SDK 并排解压，从 [SKILL.md](../skills/lycheeui-addon/SKILL.md) 开始。Use its own generator and template. |
| `LycheeUI-2.0.1.zip` | 独立依赖模式。Install the contained LycheeUI folder in AddOns. |
| `LycheeUI-2.0.1-embed.zip` | 手工内嵌。Load `Libs\LycheeUI\embeds.xml` before your own entry. |

2.0.1 的加载序号为 20105，混装时优先于 2.0.0 的 20104。已打开的界面沿用创建时的 Context。需要新行为时，用新库重新创建 Context 或重新加载界面。运行包不含编译工具或测试数据。

## 大插件 · Large addon

[输入生成器](experiments/compiler-stress.mjs)使用固定种子 `0x4c594332` 生成 66 个文件，包含 64 个页面、16,384 次静态引用、4,096 个不同样式和 256 个运行时表达式。同一套 [Lua 5.1 操作](experiments/compiler-stress.lua)检查每行宽高和 386 轮按钮交互。每轮覆盖悬停、按下、选中、离开和取消。加载顺序取自实际 TOC。

每个构建各跑 7 轮，轮换模式顺序并交替先后。每轮用新进程，先比较源树全部文件的 SHA-256，再解包比较业务 Lua。两个构建各自的三种 ZIP 在同一环境重复构建字节相同。56 次运行的交互校验值均为 `79629301`，桩对象数均为 11。自动和静态模式各命中 16,382 次编译规则，跳过两条连续相同的输入，256 个计算表达式仍由 Lua 解析。

[20103 原始样本](experiments/20104/compiler-stress-reference.json) · [20104 原始样本](experiments/20104/compiler-stress.json) · [Windows 进程计时](experiments/measure-lua.ps1)

| 入口 / Mode | 旧 CPU · ms | 新 CPU · ms | 变化 | 旧保留堆 · MiB | 新保留堆 · MiB | 新堆采样高值 · MiB | 新 Lua 进程峰值 · MiB |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 源码 / Source | 1,640.625 | 890.625 | −45.7% | 7.69 | 6.88 | 24.48 | 36.05 |
| `dynamic` | 1,609.375 | 812.500 | −49.5% | 7.67 | 6.89 | 24.39 | 36.17 |
| `auto` | 765.625 | 625.000 | −18.4% | 20.48 | 6.98 | 19.15 | 30.61 |
| `static` | 796.875 | 640.625 | −19.6% | 20.48 | 6.98 | 19.20 | 30.65 |

每列取中位数。CPU 为加载完毕后换绑与交互阶段的 `exerciseCpuMs`。保留堆为两次完整回收后相对初始 Lua 堆的增量，包含库、页面和数据。堆每 64 行采样一次，可能错过中间峰值。进程峰值为测量结束前的工作集高值。加载时间另列在原始记录里。静态包加载 CPU 中位数两版均为 78.125 ms，源码为 62.500 → 78.125 ms。Windows 计时粒度和机器负载会影响小差异。

| 构建 / Build | 端到端耗时 · ms | Node 峰值 · MiB | 样式表 · bytes | 完整 ZIP · bytes |
| --- | ---: | ---: | ---: | ---: |
| `dynamic` | 1,097.29 | 115.06 | 0 | 1,174,119 |
| `auto` | 1,087.37 | 137.62 | 605,907 | 1,198,228 |
| `static` | 1,090.31 | 137.28 | 605,907 | 1,198,228 |

构建耗时包含启动和压缩。Node 峰值只统计构建主进程，Lua 子进程另计。静态样式表从 923,678 降到 605,907 字节，压缩后的完整包从 1,190,703 增至 1,198,228 字节。静态模式用额外的编译时间或内存换取较少的运行时解析。两个输出相同的模式有计时波动。

Windows, Node 24.18.1 and Lua 5.1.5. The first table reports median process CPU after loading, retained heap delta after two collections, a periodic heap sample and Lua peak working set. The second reports wall time including startup and compression, Node peak memory excluding child processes, raw stylesheet and complete addon ZIP size. The static fixture used 65.9% less retained heap. Its ZIP grew by 7,525 bytes.

## 实际界面 · UI workloads

[界面驱动](experiments/client-mixed.lua) · [逐轮记录](experiments/20104/client-mixed.csv) · [连续长测](experiments/20104/client-soak.csv) · [自然回收](experiments/20104/lifecycle-natural.csv) · [强制回收](experiments/20104/lifecycle.csv)

普通混合界面包含 8 颗按钮、40 条计量条、80 个动作槽和虚拟列表。[启动与按钮](experiments/20104/startup.csv)中，仅加载库的保留堆由 1,605.08 增至 1,611.84 KiB。完整离线场景自然回收的 CPU 中位数为 734.375 → 718.750 ms，逐阶段回收为 671.875 → 671.875 ms。隐藏并回收后保留堆为 4,431.05 → 4,441.22 KiB，两版均为 909 个桩对象。单控件压测的节省不会等比例出现在整套界面。

在 1160 × 580 的正式服模拟器里，每个构建跑了 7 轮独立进程。每轮累计 10,800 帧、1,391 次行绘制。两版活动阶段进程 CPU 中位数均为 2,734.375 ms。首次记录的六个同状态画面哈希全部相同。末帧 Lua 堆为 9,224.05 → 9,212.02 KiB，隐藏、重开并回收后为 4,277.17 → 4,280.84 KiB。末帧工作集为 255,564 → 255,524 KiB，包含宿主和软件渲染器。

长测另用两个独立进程，每版连续 108,000 帧，不在中途强制回收。两版都完成 13,811 次行绘制。从 10,800 到 108,000 帧，堆分别为 9,224.05 → 9,226.59 KiB、9,212.02 → 9,214.55 KiB。隐藏和重开时本场景的活动计数均归零。一次长测能检查这个场景的累积趋势，无法覆盖所有宿主。

The mixed UI had the same median process CPU in both versions across seven runs. Over the final 97,200 frames of each separate long run the heap rose about 2.53 KiB. The reset checks for timers, events and glow use a separate unmodified session at the same tick.

### 列表短测的波动 · List timing variability

[首次 7 轮](experiments/20104/collections.csv)与[补测 21 轮](experiments/20104/collections-repeat.csv)各自启动独立进程。整行滚动在前后两批里分别为 16.16 → 19.69 和 16.57 → 20.77 微秒，切换选中行分别为 8.02 → 9.56 和 9.04 → 10.08 微秒。两个独立进程中相同操作的绝对耗时波动较大。

为区分调度噪声和操作本身，补做[同进程交替测试](experiments/paired-lists.lua)。两个独立 Lua 环境各自加载运行库和控件，预热后交替执行 41 组，每组每版各 400 次，计时区间不做指令采样。另取 400 次，每 211 条 Lua 指令采样一次。六项采样计数逐项一致，切换选中行的新版与旧版配对耗时比中位数为 1.006，整行滚动为 0.987，全部六项介于 0.987 和 1.011。保留[配对原始记录](experiments/20104/collections-paired.csv)，不将短测单独解读为稳定提速或退化。

Independent short runs showed slower selection and scrolling. In 41 alternating pairs within one process, median paired time ratios across the six operations ranged from 0.987 to 1.011. Lua instruction samples matched. These are microbenchmarks with a substitute UI.

## 独立接入 · Independent consumer

验收时只向单独的 Agent 提供两份开发 ZIP 和一个空工作目录。它用交付的生成器创建 MoonWatch，查组件和材质，加入徽章、点击、动态主题及两张宿主私有图，严格检查后打三种包，再解压运行。原始接入发现两个易错点和一个实际绘制问题。

1. 默认命令容易引用已安装的旧版。已把相邻目录解压和只读校验放到 Skill 快速路径。比对本机时只读交付清单中的文件，个人笔记保留。
2. 模板主色与 StudioKit 不同。复位检查先记录当前主题的原始值。已在中英文指引补充说明。
3. 高度从 40 换到 52 并改圆角后再复位，原图有 1,106 个像素不同。胶囊现在能恢复原来的切片和采样，已扩展的贴片隐藏后留作复用。[原记录](experiments/20104/consumer-before.json)与[修复后记录](experiments/20104/consumer.json)保留了读值和画面哈希。

在 12.1.7、120107、zhCN、660 × 380、D3D11 WARP 环境，源码和三种解压包各检查 9 个状态，逐状态对应的 36 张画面全部一致。点击、按住、切主题、换实例材质、关闭重开、清除覆盖和完整复位都经过操作。四份初始图与复位图均相同。`/moonwatch` 可打开静态包。每个入口另用 Lua 桩跑 10 轮，首次从 45 增至 76 个对象，之后稳定。这里统计的是桩对象。

The independent agent used only the portable SDK and Skill. It found stale discovery instructions, a sample-specific color assumption and a capsule reset mismatch. The replay now checks nine states across source and three extracted builds, exact reset, theme changes, private material inheritance, close and reopen, and warm reuse. See the [consumer harness](experiments/consumer.mjs), [source](../tests/fixtures/moonwatch.lua), [materials](../tests/fixtures/moonwatch-materials.lua) and [object checks](../tests/fixtures/moonwatch-smoke.lua).

## 交付检查 · Delivery checks

- [随机输入](../tests/robustness.test.mjs)用 `0x5120cafe` 固定输入。1,024 组转义、中文、长字符串、注释和数组与 Lua 5.1 逐字节核对。覆盖 13 种动态表达式、512 张有效 TGA、2,048 个损坏变体和异常 UV。构建失败后检查源文件和上次 ZIP。另有 [1,024 组数值样式](../tests/utility_families.lua)核对顺序、组合状态、容器、别名和自定义尺寸方法。
- [接口核对](../tools/check-docs.mjs)从本版 Lua 导出 138 个 `C` 入口和 140 个库、Context、Motion 与客户端方法。核对签名和 79 个选项列表，合计 822 个选项、29 组枚举。从源代码直接读取的 395 个选项条目另行对照。转发给其他组件的选项仍需测试具体行为。[命令验证](../tools/doc-commands.mjs)只运行受支持的示例查询、生成器和构建参数，输出定向临时目录，发布命令由独立测试验证。
- [错误注入](../tests/delivery.test.mjs)在临时 SDK 中把版本改为 `0.0.1`，另测接口号漂移、同版本改文档、安装技能差异、损坏的运行文件、失效锚点、错误方法、拼错选项和截断四种 ZIP。失败时原有交付包保持原样。`SDK-MANIFEST.json` 保存除自身外随包文件的 SHA-256。代码仓库以当前源码为准，解压的 SDK 以该清单为准。
- [记录核对](../tests/evidence.test.mjs)按原始数据重算两张性能表，校验样本版本、编译器摘要、输出一致性与接入证据。对照了 [70 个中英文模板状态](experiments/20104/starter.json)、[32 个 StudioKit 状态](experiments/20104/studio.json)及 [14 页共 107 个材质部位](experiments/20104/skin-coverage.json)。运动页面与另一次未换肤、同一时刻的画面对比。[材质切片](experiments/20104/material-slices.json)使用 4 组尺寸和 2 档缩放，6 组对照单图和九切片，另 2 组在 18 × 14 的极小尺寸下都回退到九切片。8 组画面逐像素一致。
- [文档样例](../tests/manuals.test.mjs)和[附带宿主的示例](../tests/examples.test.mjs)覆盖 34 个当前版本 Lua 代码块，双语相同代码复用一份运行结果。另有 2 段历史 1.x 示例只做语法检查。字面量选项按组件元数据核对，宿主自定义的样式变体另测实际颜色和状态。英文指南与中文指南的组件、方法、命令和可执行示例逐项核对。

[三档界面核对](experiments/20104/gallery-recheck.json)覆盖中英文、0.8 到 1.25 倍缩放下的 204 张画面。与 20103 的对照中有 189 张逐字节相同。其余 15 张只改变设置页快捷键按钮边缘。该按钮初始宽度为 1，布局后宽度为 354。旧版一直用 7 块贴片，新版使用与直接创建 354 × 40 按钮相同的 1 块胶囊，取样坐标相同。独立接入者另做 9 组主题和材质复位对照，像素差异均为零。

Of the 204 gallery screenshots, 189 matched the previous build byte for byte. The remaining 15 changed only at the edges of the key recorder. The resized control now samples the same single capsule as a control created at its final size. All nine independent reset comparisons had zero differing pixels.

### 安装包与客户端 · Packages and clients

[解包记录](experiments/20104/packages-final.json)包含独立包、嵌入包和 4 个示例的摘要。每份运行库逐个核对 68 项文件。6 个旧构建分别先加载和后加载，12 次组合均保留已有 Context，且能处理等待中的动画。静态和动态示例的初始、选中、换色及紧凑布局画面逐项一致。

8 份客户端接口快照和 4 份接入示例的 `issues`、`diagnostics` 均为空。每份库快照仍有 155 处 `unresolved`。在 120107 上，151 处是调用，含 86 处 `getmetatable` 和 `setmetatable`，另有 4 处动态挂钩。它表示检查器无法静态确定目标。模拟器操作使用 120107，其他接口只核对快照和加载清单。

[发布前检查](../tools/release.mjs)会核对版本、清单、文档和接口。`--all` 还会执行文档里的示例。此版检查 34 份 Markdown、36 段 Lua、3 段 JSON 和去重后的 66 条命令，其中 54 条由文档检查器实际执行。另跑 16 项示例及记录测试。用 `--installed-skill` 可同时比对本机已安装的 9 个文件（含 MIT 许可证）。它只读目录，不会删除或覆盖个人内容。独立复验发现预检的首行文字会妨碍脚本解析。预检成功后现在只输出一个 JSON 对象，测试会直接解析完整输出。

The package check compared all 68 runtime files in each archive and exercised both load orders for six earlier builds. Eight client snapshots and four example addons had no reported issues or diagnostics. The validator could not statically resolve 155 targets per library snapshot. Only the retail 120107 interface was exercised in the emulator. Use `--installed-skill` for a read-only comparison of the nine installed files, including the MIT License. The preflight now prints a single JSON object for automated consumers.

## 如何复跑 · Reproduce

从解压出的 `LycheeUI-SDK/` 或完整仓库根目录执行。预检使用并排解压的 Skill。生成固定种子样本和执行编译只需本地依赖。CPU 分段计量另需 Windows 和 PowerShell 7。两套构建对照时，`--against` 指向保留的旧 SDK 根目录。

```sh
node tools/release.mjs --preflight --installed-skill ../lycheeui-addon
node tools/check-docs.mjs --run
node tools/test.mjs
node docs/experiments/compiler-stress.mjs --small
node docs/experiments/compiler-stress.mjs --cpu --rounds 7 --against ../LycheeUI-SDK-20103 --output compiler-samples.json
node tools/release.mjs --all
node tools/release.mjs --check
```

需要验收交付包和四个示例时，先在源码根目录构建下列示例，再运行检查。使用 `--clients` 需要对应产品的本地接口快照。模拟器复跑需要 Lychee Dev Toolkit、客户端快照和图形环境，见[画面验收](emulator.md)。

```sh
node tools/build.mjs examples/LycheeDemo --mode static --strict
node tools/build.mjs examples/LycheeDemo --mode dynamic --out dist/demo-dev.zip
node tools/build.mjs examples/StudioKit --mode auto --strict
node tools/build.mjs examples/LycheeGallery --mode dynamic --strict
node tools/verify-release.mjs --clients --emulator --bundle
```

加上 `--bundle` 会在检查成功后打出完整套件，并在临时目录重新解包核算每个文件。套件内的校验表覆盖五个 ZIP 和许可证，发布页的校验表额外覆盖整个套件。去掉该参数仍可独立验收四包与示例。

用仓库源码运行 `node docs/experiments/consumer.mjs` 重建接入证据。复跑 20104 的历史列表数据时，使用对应版本源码和 [21 轮驱动](experiments/recheck-lists.mjs)、[41 组配对驱动](experiments/paired-lists.lua)。两者默认读取 `dist/before-20103/LycheeUI`。系统 Lua 5.1 需有 `alien` 模块以访问高精度计时器。重新录制会更新实验记录，避免在要做原样对比的 SDK 上覆盖记录。

**边界**　静态检查识别明确声明与可证明的字面表达式，无法穷举间接回调、跨文件别名、动态路径或执行顺序。动态表达式保留给 Lua。只有确定是专用资源目录时才设置 `exclusiveDir`。离线契约和模拟器没有覆盖实机战斗保护、受限值行为、其他插件干扰、输入法、实际 GPU 时间、显存或游戏帧率。客户端清单检查、模拟器操作和实机验证应分别记录。

The scanner never runs host addon logic. It cannot prove arbitrary Lua data flow, callbacks or dynamically constructed asset paths. Keep ambiguous inputs in Lua. Run the emulator scripts in a source checkout when collecting new evidence. Live combat restrictions, restricted values, interactions with other addons, IME, hardware GPU time, VRAM and in-game FPS remain outside this verification.
