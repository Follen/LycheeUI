# 验收真实插件和交付包

LycheeUI 2.0.1 · Build 20105

## 检查加载与资源

沿用[打包步骤](compiler.md)的 `$Lib`、`$Name`、`$Run`、`$Zip` 和 `$Build`。只对刚生成的本地 ZIP 使用以下命令。解压到全新目录，避免旧文件补齐漏打包的依赖。

```powershell
$Extract = Join-Path $Run 'unpacked'
Expand-Archive -LiteralPath $Zip -DestinationPath $Extract
$TestAddon = Join-Path $Extract $Name
$Entries = Get-ChildItem -LiteralPath $TestAddon -File -Filter '*.toc'
if (-not $Entries) { throw 'Missing addon TOC' }
$Entries | ForEach-Object { Get-Content -LiteralPath $_.FullName }
if (-not (Test-Path -LiteralPath "$TestAddon/Libs/LycheeUI/embeds.xml")) { throw 'Missing embedded library' }
$Sheet = Test-Path -LiteralPath "$TestAddon/Generated/Styles.lua"
if ($Sheet -ne ($Build.compiled -gt 0)) { throw 'Unexpected style sheet' }
```

逐个追踪 TOC 和 XML，确认库只加载一次，生成表在库之后、首次创建 Context 之前。确认真实资源路径、字体、宿主依赖和附带许可证。对插件自己的入口 Lua 比较源码和解压文件的哈希。原本只有独立依赖且使用手工打包的工程按其清单检查，跳过上面的内嵌断言。

## 运行 UI

优先用项目现有的 UI 测试。有 Lychee Dev Toolkit 时，先检查 `lycheedev emulate run --help` 和 `lycheedev emulate screenshot --help`。没有模拟器时仍可完成可用的检查，报告视觉和交互待验项。

下面适用于生成器创建的未改名样例，`$TestAddon` 也可直接设为未打包的内嵌插件路径。替换示例后使用插件实际支持的窗口入口。不要让检查逻辑在玩家客户端自动执行。

```powershell
$Slash = '/' + (Split-Path -Leaf $TestAddon).ToLowerInvariant()
$Test = lycheedev emulate run --addon "$TestAddon" --blizzard-ui minimal --slash "$Slash" --frames 30 | ConvertFrom-Json
if (-not $Test.ok -or $Test.data.lua_errors -or $Test.data.receipt.lua_errors) { throw ($Test | ConvertTo-Json -Depth 7) }
$Shot = lycheedev emulate screenshot --addon "$TestAddon" --slash "$Slash" --viewport 1280x800 --locale zhCN --ui-scale 1 --adapter warp --out "$Run/panel.png" | ConvertFrom-Json
if (-not $Shot.ok -or $Shot.data.manifest.missing_assets) { throw ($Shot | ConvertTo-Json -Depth 7) }
```

独立依赖版可先加载独立运行库，然后加载插件。此处 `$Runtime` 指含 `LycheeUI.toc` 的独立库目录，`$Addon` 指独立依赖版样例。

```powershell
$Slash = '/' + (Split-Path -Leaf $Addon).ToLowerInvariant()
lycheedev emulate run --blizzard-ui minimal --addon "$Runtime" --addon "$Addon" --slash "$Slash" --frames 30
```

打开实际尺寸截图，检查文字、圆角、边框、图标和选中态。执行操作时使用当前版本支持的输入回放或客户端，验证控件真正响应。若使用 `emulate start`，选用独立会话标识，在清理阶段只停止自己启动的会话。

## 对照操作

1. 使用斜杠命令打开模板，初始徽章显示待确认。检查按钮悬停、按下、移出和点击。
2. 点击标记就绪，徽章显示已就绪。选中状态下切换配色，再移开鼠标，选中态应跟随新颜色。
3. 关闭，重新打开。确认状态保留，重复操作不会叠加窗口或响应多次。撤销确认、切回原配色，应恢复初始样式。
4. 对同一版本的源码、动态包、自动包和静态包重复这些操作。用相同分辨率、缩放、语言与输入时序比较结果。先记录初始颜色，不要把其他示例的主色当成默认值。改高度和圆角再复位，核对边缘采样。切换两张私有材质，同状态传 `nil` 清除覆盖，核对继承图片。对支持多语言或多客户端的插件补验目标组合。
5. 对实际功能补测空数据、长文本、禁用、回收和必要的动态样式分支。列表滚动关注复用后的图标、悬停及旧回调。计时和发光关注隐藏、暂停、恢复与到期。
6. 有性能要求时分开测加载未开窗、首次打开、第一次悬停、重复操作与关闭后常驻。记录 Lua CPU、临时分配、回收后的保留量和新增原生对象。模拟器和 Lua 堆数据不能代替实机帧率、显存或战斗中的验证。

交付时给出插件路径、打开方法、库版本与实际构建模式、检查结果、产物路径和未测范围。遇到错误时附第一条报错及能复现的操作。

源库自带 `node docs/experiments/starter.mjs`，在临时目录创建中英文样例并验证两种接入与三种构建。材质、控件和动画回退另查 `docs/emulator.md`。只在配备工具链的维护机上执行，玩家无需这些工具。
