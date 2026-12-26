# LycheeUI 样式编译与打包

LycheeUI 2.0.1 · Build 20105

## 1. 先分清输入、工具和输出

`$Addon` 指向包含 TOC 的消费插件源码目录。`$Lib` 是匹配版本的完整 LycheeUI 源库。`$Out` 是源码目录之外的独立产物目录。`tools/build.mjs` 扫描消费插件，用项目内的 Lua 5.1 样式编译器生成静态数据，组装整包 ZIP。业务 Lua 仍以源码交给客户端执行。

- 开发机使用 Node.js 24.2+ 与 Lua 5.1。默认找 `lua`，也可用 `LUA51` 指向解释器可执行文件。不要把工具目录、Node 或桌面 Lua 发给玩家。
- 独立运行包、嵌入包与技能包均不带编译器。需要预编译时使用对应版本源库，或将下方 `$Lib` 指向 `LycheeUI-2.0.1-sdk.zip` 解压后的 `LycheeUI-SDK`。看 `compiled` 判断静态样式数量，看 `materials.compiled` 判断材质是否已编译。
- 检查选定版本的 `docs/compiler.md`、`tools/agent.mts help` 和 `tools/build.mjs`。以下命令从包含 `LycheeUI-SDK` 和 `TrailKit` 的同级目录运行。其他系统直接替换变量路径即可。

```powershell
$Lib = (Resolve-Path -LiteralPath './LycheeUI-SDK').Path
$Addon = (Resolve-Path -LiteralPath './TrailKit').Path
$Out = Join-Path (Get-Location).Path 'artifacts'
node --version
if ($env:LUA51) { & $env:LUA51 -v } else { lua -v }
node "$Lib/tools/agent.mts" help
```

## 2. 编写前查签名，编写后查样式

```powershell
node "$Lib/tools/agent.mts" component Button
node "$Lib/tools/agent.mts" options Button
node "$Lib/tools/agent.mts" token primary --addon "$Addon"
node "$Lib/tools/agent.mts" states
node "$Lib/tools/agent.mts" icons mono-
node "$Lib/tools/agent.mts" complete 'selected:hover:bg-' --target Button --addon "$Addon"
node "$Lib/tools/agent.mts" inspect 'selected:hover:bg-selected-hover' --target Button --addon "$Addon"
node "$Lib/tools/agent.mts" check "$Addon" --strict
if ($LASTEXITCODE) { throw 'Fix the reported styles before packaging' }
```

查单个组件先看 `signature`、`slots`、`variants`、`options`。`slotCheck=runtime` 表示需要实际创建该组件验证插槽。PowerShell 中给包含 `$` 的类名加单引号，避免 Shell 把私有颜色名展开成变量。需要编辑器补全时可用 `node "$Lib/tools/agent.mts" snippets --addon "$Addon" --out "$Out/lycheeui.code-snippets"` 生成文件，按项目习惯导入。

### 处理诊断

| 类型 | 严格检查 | 处理 |
|---|---|---|
| `invalid` | 失败 | 按文件行列定位，先查目标组件插槽，再查类名、Token、别名和当前版本。 |
| `conflict` | 失败 | 同一条件和属性存在冲突。例如 `w-32 w-48`。保留期望值，确实有状态差异时写成条件规则。 |
| `hot` | 失败 | 将样式选择、解析、组件创建移出逐帧回调。把频繁变化的值送给现有控件的公开更新方法。 |
| `dynamic` | 提示 | 拼接、变量或复杂表达式留给运行时解析。用真实输入覆盖每个分支，检查生成包里的动态回退。 |

`check` 做静态扫描，不会替你运行宿主 Lua。遇到间接调用、自定义封装、动态别名和自建加载器，要额外走真实加载路径。确保每条命令退出码和 JSON 诊断都符合预期。

### 插件私有工具类与主题

先在 `CreateContext` 中声明 `utilities` 和 `themeDefaults`。仅在静态分析无法推断时，用消费工程根目录的 `lycheeui.json` 补充同名定义。可按下面的例子配对。

```json
{
  "themeDefaults": { "privateTint": [0.12, 0.62, 0.56, 1] },
  "utilities": { "badgeButton": "rounded-full bg-$privateTint label-contrast" }
}
```

```lua
local ui = L:CreateContext({
    addon = addon,
    media = not ns.LycheeUI and L.media or nil,
    themeDefaults = { privateTint = { 0.12, 0.62, 0.56, 1 } },
    utilities = { badgeButton = "rounded-full bg-$privateTint label-contrast" },
    liveColors = true,
})
```

配置文件只是构建期提示。运行时仍要提供相同定义，避免源码和发布包颜色不同。生成规则保留 Token 引用。在当前版本中将相同的类名赋给不同类型的目标时，各自检查插槽。

## 3. 选择交付方式

| 任务 | 建议 |
|---|---|
| 日常写 Lua、无工具链、希望保持独立依赖 | 直接运行宿主源码，并确保运行库按 TOC 顺序加载。 |
| 常规嵌入分发 | 选 `auto`。参考版本从 32 个可生成的去重样式键起写入静态表。以实际构建报告为准。 |
| 验证预编译路径或大量不同样式 | 选 `static`。可生成的规则进入静态表，动态表达式仍按需解析。 |
| 调试或对照 | 选 `dynamic`。仍会生成嵌入库的完整 ZIP，但不生成样式表。 |

在输出前检查是否已有同名产物。下面使用新目录以保存原包。`$Lib`、`$Addon` 和 `$Out` 延用前文，目录名决定 ZIP 内的顶层插件名。

```powershell
$Name = Split-Path -Leaf $Addon
$Run = Join-Path $Out ([guid]::NewGuid().ToString('N'))
$Mode = 'auto'
$Zip = Join-Path $Run "$Name-$Mode.zip"
$Report = node "$Lib/tools/build.mjs" "$Addon" --mode $Mode --strict --out "$Zip"
if ($LASTEXITCODE) { throw 'Build failed' }
$Build = $Report | ConvertFrom-Json
$Build | Select-Object addon, version, build, keys, compiled, pooled, generatedBytes, zipBytes, path
$Build.diagnostics
```

需要比较时用同一份输入分别传 `static`、`dynamic` 和 `auto`，每次换一个输出文件。`compiled=0` 对小型自动构建、无静态样式或动态模式是正常结果。强制静态仍为零时检查 `uses`、`keys`、诊断和扫描范围。模板在当前版本有可静态生成的规则。命名但动态计算的别名或 Token 会保留到运行时。`--strict` 仍会检查同一串里能确定的独立类名。含运行时代码或动态表达式的材质模块整体保留。

## 4. 排除常见的打包问题

- `No TOC at the addon root` 通常表示把上一级目录、源库或 ZIP 路径当作 `$Addon`。
- `Generated/Styles.lua` 是构建器的保留路径。不要向源码手动添加生成表或它的加载语句。若存在用户文件，先确认归属并迁移引用。
- 如果库加载早晚错误、多个入口或 Include 循环，逐一检查顶层 TOC 和嵌套 XML。预期顺序为库、可选生成表、创建 Context 的业务脚本。
- 输出中的 `Libs/LycheeUI` 来自所选源库。构建器保留其他依赖声明。编译包会在输出 TOC 里去掉对 `LycheeUI` 的硬依赖，独立开发版的源 TOC 保留原样。
- 核对所选版本 `tools/build.mjs` 中的 `gameFile` 和收集规则，特别注意额外媒体格式、符号链接及构建目录。对照 ZIP 内容，避免漏掉宿主依赖。
- 运行[包与界面验收](verification.md)再交付。编译数量、ZIP 大小和构建时间各有不同含义，无法单独证明游戏内性能。

## 材质模块

在 TOC 中先引入纯数据 `Materials.lua`，再加载使用 `ns.Materials` 的页面。用 `{"materials":{"source":"Materials.lua","atlas":true}}` 配置。工具不会执行宿主业务脚本。动态表达式继续用 Lua。只有纯私有目录才可声明 `exclusiveDir`，共享或动态引用的图片保留。图集可能增大解码占用，检查 `sourceRgbaBytes` 与 `atlasRgbaBytes`。

```powershell
node "$Lib/tools/agent.mts" materials Button
node "$Lib/tools/agent.mts" skin "$Lib/examples/StudioKit"
node "$Lib/tools/build.mjs" "$Lib/examples/StudioKit" --mode auto --strict --out "$Out/StudioKit.zip"
```

按源库 `docs/materials.md` 验证格式、交互、换色和复位。查 `docs/experiments/studio.mjs` 确认原始 Lua、动态、自动、静态四种产物的实际行为。
