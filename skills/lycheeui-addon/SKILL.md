---
name: lycheeui-addon
description: 用 LycheeUI 2.x 为魔兽世界创建、改造和调试第三方 Lua 插件，处理控件、主题 Token、交互状态、虚拟列表、计时与发光。适用于 LycheeUI 样式检查、预编译、打包和模拟器验收。Use for WoW addons consuming LycheeUI and its optional style compiler, including existing projects and standalone or embedded installs.
---

# LycheeUI 插件开发

LycheeUI 2.0.1 · Build 20105 · [MIT](LICENSE)

For English requests, use the [end-to-end English workflow](references/english.md). It includes the same starter, compiler modes and verification steps.

以交付可加载的宿主插件为目标。先确认用户要新建插件、修改已有界面，还是只检查或打包。已有工程沿用原始入口、语言、目录、存档和发布流程，改动范围由用户任务决定。

本版支持八组动态 Token 与分层材质。先查 `node tools/agent.mts materials Button`，再读[换肤范例](references/authoring.md#主题与材质)。使用匹配源库的 `docs/tokens.md`、`docs/materials.md` 和 `examples/StudioKit/`。旧副本只使用已有 API。See [live tokens and materials](references/english.md#live-tokens-and-materials).

## 先定位三个目录

- `Skill` 是本文件所在目录，脚本和模板均相对它定位。
- `Addon` 是消费插件的源码根目录，包含顶层 TOC。检查所有目标客户端的 TOC 和 XML，包括库加载顺序。沿用项目的 Interface 编号。
- `Lib` 是与项目匹配的 LycheeUI 根目录。先查项目固定版本和随附的 `Libs/LycheeUI`，再找工作区同级的 `LycheeUI`、解压的 `LycheeUI-SDK` 或用户给的路径。核对 `Runtime/Core/Core.lua` 中的内部版本、`embeds.xml` 和 `Media`。编译使用同版 SDK 或源库里的 `tools/agent.mts`、`tools/build.mjs` 和 `tools/compiler.lua`。仅有运行包也能直接编写、运行和手工嵌入插件。

从同一份完整库获取运行文件。打包器会用它所属源库替换输出中的嵌入副本。发现源码在改版、缺少文件或版本不一致时，先用可复现的同版快照验证，保留用户指定的版本。避免把不同构建的文件拼在一起。

## 按任务进入

1. **新建插件**。优先使用 [生成器](scripts/new-addon.mjs)。它创建新目录并自带可操作的[示例界面](assets/Main.lua)。若没有 Node，可按[插件开发](references/authoring.md)手工接入。已有插件直接读其入口，在原有 Context 中接入。
2. **编写界面**。按[插件开发](references/authoring.md)选组件、设置主题、处理生命周期和性能。通过当前源库的 `API.md`、`docs/agent-guide.md` 及 `tools/agent.mts component` 查询签名和选项。用组件工厂和公开回调，避免依赖库内部字段。按需打开相应专题文档。
3. **检查、编译或打包**。按[编译器与诊断](references/compiler.md)检查样式并选择模式。普通 Lua 支持直接运行，可静态确定的样式与材质按需预编译。保留动态输入、私有主题和宿主代码。开发工具只在开发机运行。
4. **验收**。按[验收流程](references/verification.md)验证实际加载、主要交互、资源与交付包。报告实际运行过的命令、结果和未测范围，明确区分静态检查、离线模拟和游戏内验证。

## 新插件最快路径

把 `lycheeui-addon-2.0.1.zip` 和 `LycheeUI-2.0.1-sdk.zip` 解压在同一空目录，得到并列的 `lycheeui-addon/` 与 `LycheeUI-SDK/`。在它们的上一级目录运行以下 PowerShell。预检只读，成功时标准输出是单个 JSON 对象。自动化先检查退出码，再读取 `docs.build` 和 `installedSkill`。若版本不一致，先保留本地定制，重新选择同一构建。示例用正式服 12.1.7 的 `120107`。

```powershell
$Skill = (Resolve-Path -LiteralPath './lycheeui-addon').Path
$Lib = (Resolve-Path -LiteralPath './LycheeUI-SDK').Path
node "$Lib/tools/release.mjs" --preflight --installed-skill "$Skill"
if ($LASTEXITCODE) { throw 'SDK and Skill must match' }
$Addon = Join-Path (Get-Location).Path 'TrailKit'
node "$Skill/scripts/new-addon.mjs" "$Addon" --library "$Lib" --interface 120107
if ($LASTEXITCODE) { throw 'Scaffold failed' }
node "$Lib/tools/agent.mts" check "$Addon" --strict
if ($LASTEXITCODE) { throw 'Style check failed' }
```

如果使用已安装技能，改用 `$Skill = Join-Path $HOME '.codex/skills/lycheeui-addon'`。只有 SDK 时可用 `$Skill = Join-Path $Lib 'skills/lycheeui-addon'`。源库根也可以作为 `$Lib`。查询方法用 `node "$Lib/tools/agent.mts" api ui:Set`，组件签名和选项见 SDK 的 `docs/api-index.md`。

生成器默认嵌入运行库，目标目录已存在时会停止。用 `/trailkit` 打开面板，点击标记就绪、切换配色、关闭、重开并恢复原状态。命令名来自插件目录的小写名称。把示例换成用户需要的业务逻辑后再次验收。

## 交付边界

- 保持 WoW 可直接加载的 Lua 5.1 语法。需要自定义原生 Frame、素材、回调或动态样式时保留这些扩展点。
- 插件负责业务、事件、存档和游戏操作。库负责显示与反馈。只修改需要交付的工程，构建在源码外输出。用户只要求代码或打包时无需安装进游戏或发布。
- 对新版本，以实际工具帮助、公开接口和最小运行验证为准。若缺少可选编译器，先完成可独立完成的源码和运行包验证，并指出编译所缺的具体文件或环境。
