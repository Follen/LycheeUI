# LycheeUI 2.0.1

从[中文接入指南](docs/agent-guide.md)或 [English integration guide](docs/agent-guide.en.md) 开始。两份指南有同一套从空目录到可交互插件的命令。仓库版 [lycheeui-addon](skills/lycheeui-addon/SKILL.md) 含独立模板和生成器。

1. **为其他插件开发**。先看宿主 TOC、加载顺序和已有 Context。只在宿主维护页面、翻译、数据与私有图片。用 `node tools/agent.mts component Button` 查构造函数，`materials Button` 查材质。手工嵌入和独立依赖都能直接运行。可选构建仅修改输出副本。
2. **维护库**。改 `Runtime/` 对应模块，跨端能力走 [Client Gate](Runtime/Core/ClientGate.lua)。静态默认不跟踪主题。改图集时同步生成器和索引。在库根运行 `node tools/test.mjs`、`npm --prefix tools run typecheck`，涉及视觉再运行 [模拟器验收](docs/emulator.md)。核对发布范围后再冻结版本。用 `node tools/release.mjs --all` 生成四包，`node tools/release.mjs --check` 只读核对。见[本版验收](docs/compiler-audit.md)。不要手改 `.lock`、生成表和 ZIP。
3. **验收**。检查 [八类主题参数](docs/tokens.md)、[材质和限制](docs/materials.md)、[编译行为](docs/compiler.md)、[接口](API.md)。同一套用例测原始 Lua、动态和静态包。分别报告 Lua、原生对象、模拟器和真实客户端的结果。

For an existing add-on, edit its UI source and leave generated files alone. For library changes, run the tests above and check both load orders. The [English guide](docs/agent-guide.en.md) covers options, ownership, callbacks, fallback and verification.
