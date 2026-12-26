# LycheeUI 样式与材质编译器 · Style and material compiler

LycheeUI 2.0.1 · Build 20105　|　[本版验收与性能 / Audit and performance](compiler-audit.md)

## 从哪里运行 · Getting started

在源码仓库或 `LycheeUI-2.0.1-sdk.zip` 解压后的 `LycheeUI-SDK/` 中运行。开发机需要 Node.js 24.2+ 和 Lua 5.1，普通编译无需安装 npm 依赖。确认当前目录能看到 [tools/build.mjs](../tools/build.mjs)、[tools/compiler.lua](../tools/compiler.lua) 和 `embeds.xml`。独立运行包、嵌入包和单独的 Agent 技能包均不包含编译器。已有源库可执行 `node tools/release.mjs --sdk` 生成同版开发包。

Run from the source root or the extracted `LycheeUI-SDK/` directory. The standalone, embedded and agent skill archives omit the compiler. Use `node tools/release.mjs --sdk` in the repository to build the matching SDK. Install Node.js 24.2+ and Lua 5.1 on the development machine. No npm install is needed for these commands.

```sh
node tools/build.mjs examples/LycheeDemo --mode static --strict
node tools/build.mjs examples/StudioKit --mode auto --strict
```

| 运行后看哪里 / Output | 判断是否生效 / What to check |
| --- | --- |
| `dist/LycheeDemo.zip` | `compiled: 6`，压缩包内有 `LycheeDemo/Generated/Styles.lua`。示例另有一处运行时表达式，出现 `dynamic` 提示正常。Six static keys and one intentional dynamic expression. |
| `dist/StudioKit.zip` | `compiled: 0` 仅指样式。看 `materials.compiled: true` 和 `materials.atlas.images: 9`。九张小图合成 `StudioKit/Generated/Materials.tga`，材质索引写入包内的 `StudioKit/Materials.lua`。The material compiler built the atlas without emitting a stylesheet. |

换成自己的插件时，传入包含 TOC 的目录，例如 `node tools/build.mjs ../MyAddon --mode auto --strict`。解压 `dist/MyAddon.zip`，将其中的 `MyAddon/` 放入游戏的 `Interface/AddOns/`。开发机保留原始 Lua、图片和配置。

Pass your own addon directory in place of the example. Extract the resulting ZIP into `Interface/AddOns/`. Keep the original Lua, assets and configuration in your project.

| 模式 / Mode | 样式 / Styles | 私有材质 / Private materials |
| --- | --- | --- |
| `auto` 默认 | 至少 32 个可生成的不同规则键时写表。At least 32 distinct eligible keys. | 单独判断是否编译与合图。Independent selection. |
| `static` | 只要存在可生成的规则就写表。Emit all eligible keys. | 编译声明的材质，仍保留特殊采样。Compile declared materials and respect sampling limits. |
| `dynamic` | 运行时解析。Resolve in Lua. | 保留原始数据与图片。Keep original data and images. |

## 编译器做了什么 · What gets compiled

业务脚本仍由游戏按 Lua 源码执行。运行时和离线校验用同一份 [Lua 样式解析器](../Runtime/Styles/Elements.lua)。[扫描器](../tools/scan.mjs)读取插件源码，[样式生成器](../tools/compile.mjs)整理规则与状态匹配表，[材质编译器](../tools/materials.mjs)处理私有材质和图集。[打包器](../tools/build.mjs)改内存中的副本，[Agent 工具](../tools/agent.mts)提供查询、检查和编辑器补全。

Ship the complete addon. During development the same Lua source runs without a build or a generated sheet. Node discovers styles and creates the archive. Lua 5.1 validates and resolves styles. TypeScript supplies developer tooling. All player-side code is Lua.

## 样式和材质分别判断 · Independent build decisions

`Generated/Styles.lua` 可选。静态规则去重、提取数值模板，并为组合状态预存匹配条件。每个类仍保留 Token 名。表达式、未知声明和不匹配的私有工具类走运行时解析。普通状态不创建复合匹配缓存。缓存只收 192 字节以内的规范状态，最多 128 项。

材质另用 `lycheeui.json` 声明 `materials.source`。运行 `node tools/agent.mts skin examples/StudioKit` 检查图集、解码占用与裁剪清单。三种模式下的处理条件、图片规范和整套示例见[材质编译](materials.md)。自动模式可能只编译材质。没有静态样式表也能加载这套包。

Generated styles pool repeated data, factor numeric templates and prepare compound match conditions while retaining token names. Expressions and mismatched private utilities keep runtime resolution. Simple states use no compound cache. Up to 128 canonical predicates of at most 192 bytes are cached. Declare a separate `materials.source` in `lycheeui.json`. Run `node tools/agent.mts skin examples/StudioKit` for estimated decoded bytes, atlas and removal decisions. Auto can compile a [material module](materials.md) without emitting a stylesheet.

## 一次构建 · One build

在库根目录使用 Lua 5.1 和 Node.js 24.2+。解释器路径可通过环境变量 `LUA51` 指定。替换为自己的插件根目录时，保持目录名与游戏插件名一致。

The directory name becomes the ZIP root and the in-game addon name. Set `LUA51` to choose a Lua 5.1 executable.

```sh
node tools/agent.mts check examples/LycheeDemo --strict
node tools/agent.mts inspect "selected:hover:bg-selected-hover" --target Button
node tools/agent.mts complete "hover:bg-" --target Button --addon examples/LycheeDemo
node tools/agent.mts snippets --out dist/lycheeui.code-snippets --addon examples/LycheeDemo
node tools/build.mjs examples/LycheeDemo --mode static --strict
node tools/build.mjs examples/LycheeDemo --mode dynamic --out dist/demo-dev.zip
node tools/build.mjs examples/LycheeGallery --mode auto --strict
```

```text
examples/LycheeDemo/             dist/LycheeDemo.zip
  LycheeDemo.toc                   LycheeDemo/
  Main.lua                           LycheeDemo.toc
  Views/Controls.lua                 Libs/LycheeUI/embeds.xml
                                     Libs/LycheeUI/Runtime/...
                                     Libs/LycheeUI/Media/...
                                     Generated/Styles.lua
                                     Main.lua
                                     Views/Controls.lua
```

1. 示例在源码开发时可用独立版 `_G.LycheeUI2`。发布包优先用 `ns.LycheeUI`。创建 Context 时指定 `addon=addon`，其中 `addon` 为当前 Lua 文件的第一个变参。参见 [Main.lua](../examples/LycheeDemo/Main.lua) 与 [Controls.lua](../examples/LycheeDemo/Views/Controls.lua)。
2. 递归扫描插件的 Lua 文件。跳过依赖库、测试、生成目录、构建目录与符号链接。扫描与打包清单分开处理。打包保留其他依赖、游戏可用的媒体与许可证文件。实际扩展名见 [gameFile](../tools/build.mjs)。`Libs/LycheeUI` 由当前库填充。`Generated/Styles.lua` 为打包器保留路径。ZIP 放在源目录外。
3. 每个顶层 TOC 单独处理。缺少库入口时在首条加载语句前嵌入。已有入口时保留顺序，沿引用的 XML 追踪 Include，紧跟库注册样式表，再由插件创建 Context。生成目录 `Generated` 位于加载它的 TOC 或 XML 同级。嵌入包只移除对独立 LycheeUI 的硬依赖，其他依赖保持不变。自建加载器须保证依赖在前。循环、重复入口、引用保留表和可识别的提前创建 Context 会报错。源码不变。
4. `dynamic` 不写表。`static` 有可生成规则就写表。`auto` 默认按去重后可生成的键数判断，从 32 个开始写表。小插件或大量行共用几条样式时，运行期缓存已经足够。规模接近临界点时用真实页面测量。见[本版大样本](compiler-audit.md)及[小样本和首次打开的基线](performance-final.md)。
5. 在 VS Code 用户代码片段目录或工作区 `.vscode` 放置生成的 `.code-snippets`。补全和检查使用当前插件的别名。开发工具自身的类型检查执行 `npm ci --prefix tools` 和 `npm --prefix tools run typecheck`，打包命令无需该安装步骤。

Development can use the standalone global. The packaged addon uses its own namespace and passes the real addon name to `CreateContext`. Each root TOC installs one embedded library. The optional sheet loads immediately after the library, including through an XML import. The Generated folder sits beside the importing TOC or XML. The builder removes the hard dependency on standalone LycheeUI from the embedded ZIP and preserves the source tree and other game dependencies. The output must be outside the input directory. Special loaders remain responsible for dependency order.

`dynamic` omits the sheet. `static` emits all usable entries. `auto` starts at 32 distinct eligible keys. This threshold is a packaging heuristic. Small and repetitive interfaces often benefit more from the runtime cache. Place the generated snippets in a VS Code workspace or user snippets directory. Install the tools development dependencies only for type checking.

## 范围、诊断与回退 · Discovery and fallback

| 输入 / Input | 处理 / Behavior |
| --- | --- |
| `classes="bg-card rounded-lg"`、字面量数组 / literal arrays、`C.Classes(frame,"bg-card")` | 识别转义、多行和长括号，跳过注释。相同源码键只发一份，重复结构共享。One rule per exact key. Identical subtrees are shared. |
| `classes="text-"..tone`、条件或有变量的数组 / expressions | 报告 `dynamic`，运行期解析整个表达式。Never emit a literal prefix as the complete declaration. |
| `utilities`、`themeDefaults` | 从无歧义的字面量提取。若运行时动态生成，可在插件根放构建专用 `lycheeui.json`。Only unambiguous declarations are inferred. |
| `invalid`、`conflict`、`hot` | `--strict` 阻止非法类、检测到的冲突和 OnUpdate 中的直接重建。纯动态提示不阻断。Static checks are conservative and do not trace arbitrary calls. |
| 没有样式、ABI 不符、`compiled=false` | 使用 Lua 解析。Missing rows, a different style ABI or an explicit opt-out select runtime parsing. |
| 同名私有类被覆盖 / changed aliases | 逐键检查直接和嵌套依赖，受影响的规则回退。Unrelated entries remain usable. |
| `styleStats=true` | `ui:GetStyleStats()` 返回 `available compiled parsed cached`。只为调试开启。Enable counters only for profiling. |

```json
{
  "utilities": { "chip": "rounded-full h-36 bg-card label-content" },
  "themeDefaults": { "demoAccent": [0.22, 0.82, 0.70, 1] }
}
```

配置文件只帮助构建时理解动态声明。相同名称仍需在运行期传给 `CreateContext`。主题颜色按 Token 保存，实时换色不会固化到生成表。多个插件共用引擎，按 addon 查表，各自的别名与主题保持独立。相同字符串在不同组件上需要验证各自插槽。`agent.mts inspect` 对缺少静态插槽描述的目标提示运行期校验。

The optional JSON file supplies build-time knowledge only. Keep matching definitions in the live context. Generated rules retain theme references. Each consumer registers by addon name. Runtime checks cover slot types that the editor cannot prove statically. The scanner handles ordinary literal patterns and direct OnUpdate registrations. It does not execute business logic, resolve all Lua indirection or prove reachability.

[扫描测试 / Scanner](../tests/scan.test.mjs) · [成包与隔离 / Integration](../tests/build.test.mjs) · [工具 / Editor](../tests/agent.test.mjs) · [中文 Agent 指南](agent-guide.md) · [English agent guide](agent-guide.en.md)

## 交付前验证 · Preflight

```sh
node tools/check-docs.mjs --run
node tools/release.mjs --preflight
node tools/release.mjs --all
node tools/release.mjs --check
```

1. `--preflight` 校验冻结运行文件、SDK 包信息、文档与技能。成功时标准输出是单个 JSON 对象，可直接读取 `checked`、`runtimeFiles`、`docs.build` 和指定目录时的 `installedSkill`。失败时检查退出码和标准错误。两份 ZIP 并排解压时，在 SDK 根目录运行 `node tools/release.mjs --preflight --installed-skill ../lycheeui-addon`。它逐字节核对交付的九个技能文件（含 MIT 许可证），保留个人笔记。解压出的 SDK 还会按 `SDK-MANIFEST.json` 校验所有随包文件。日常修改在消费插件或库源码中进行。
2. `--all` 先实跑示例和开发命令，通过后在 `dist/` 生成独立运行包、嵌入包、SDK 和 Skill。`--sdk` 或 `--skill` 可单独生成开发包或技能包。`--check` 只读重建并比对四份 ZIP。使用同一 Node 版本和压缩环境复核。任一缺失、内容过期或版本不符都返回非零状态。
3. `--all` 和 `--check` 对每份包各输出一行 JSON，最后一行是检查摘要。开发版更新函数签名或选项后运行 `node tools/check-docs.mjs --write`，检查[自动索引](api-index.md)的差异。`--run` 会验证文档命令和示例，玩家无需执行。

From the SDK root use `node tools/release.mjs --preflight --installed-skill ../lycheeui-addon` to compare the two extracted directories without writing files. The SDK carries `SDK-MANIFEST.json` to detect edited files even when the version is unchanged. Keep addon sources outside the SDK. `--all` runs the examples and builds all four local archives. `--check` reproduces their exact bytes in memory and rejects missing or stale output. Use the same Node and compression environment. On success `--preflight` writes one JSON object to stdout. `--all` and `--check` emit one JSON line per archive followed by the check summary. On failure use the exit code and stderr. No command publishes anything.

## 静态分析边界 · Limits

直接的 `classes=` 与 `C.Classes` 字面量、字符串数组和常量拼接可以静态提取。显式声明但运行时才知道值的别名与私有 Token 保留在 Lua 中，其他词仍参与严格检查。表达式、闭包、计算下标、非 UTF-8 输入和超过扫描深度的文件保守回退。材质模块只接受单个纯数据赋值，混入代码时整个文件保持原样。扫描器不追踪任意别名、跨文件控制流、动态路径或所有间接的 `OnUpdate` 回调。`exclusiveDir` 仅限宿主明确承诺专用的目录。

至少 512 条同结构数值样式可按需展开。生成器选择最大的一组，按 1 到 8 个变化参数分列存储。当前界面保留活动规则，另保留最近展开的 128 项。普通 Lua 在没有自定义别名时，也能复用首尾尺寸变化的长样式中的固定部分。尺寸和可变属性始终分别处理。

Large families of at least 512 compatible rules can share numeric columns. The largest eligible group expands on demand. Controls retain active rules and the sheet keeps 128 recent expansions. Dynamically declared aliases and token values stay in Lua. A computed material table stays intact. Review indirect callbacks, dynamic asset access and private directories separately. See the [seeded regression tests](../tests/robustness.test.mjs) and [stress fixture](experiments/compiler-stress.mjs).
