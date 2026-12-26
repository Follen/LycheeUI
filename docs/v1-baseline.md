# LycheeUI 1.0.2 升级前实测

> 历史快照来自 Git 版本 `f77b5b7`。源码链接指向当前对应模块，复核原始行号请在该版本查看同名文件。

2026-12-26，独立库 `f77b5b7`，嵌入排序号 10002，Lua 5.1.5，Lychee Dev Toolkit 4.0.6。本文中的行号、文件数和哈希均对应旧提交。当前开发清单和复测结果见[2.0 手册](v2.md#开发版清单)。这里记录了本地源码、离线控件替身和客户端源码快照的结果，未登录游戏测帧。

## 1. 能力盘点

| 统计对象 | 结果 | 口径 |
| --- | ---: | --- |
| 冻结文件 | 31 | 逐项与 [锁定清单](../.lock) 的 SHA-256 比对，全部相符 |
| 主题字段 | 250 | `GetThemeSchema()`，含派生值和兼容别名 |
| 其中颜色字段 | 54 | `GetColorSchema()`，含状态色和别名 |
| 内置工具类 | 254 | `LycheeUI.Utilities` 的键，未乘状态和容器前缀 |
| 内置组件配方 | 10 | `ComponentRecipes`，一个配方可以服务多个工厂 |
| 通用 TGA | 20 | [Media](../Media) 共 562,006 字节。14 张常规图形、1 张图标遮罩、1 张圆角、4 张阴影 |

[主题](../Runtime/Styles/Theme.lua)可按 Context 覆盖和校验。[工具类](../Runtime/Styles/Elements.lua)已有颜色、字号、布局、状态前缀、容器条件和编译缓存。[现行约定](../API.md#L277)在构造时固定主题、配方和工具类。应用切换启动主题需要重新加载。字体另有实时更新路径。组件数量、配方数、工具类数分别统计。

## 2. 可复现的外观差异

以下均用库内 [Lua 替身](../tests/stubs.lua)构建控件，并读取绘制参数。替身不做纹理采样。接缝、光晕和像素模糊需要客户端截图验证。

| 实验 | 观察 | 对应路径 |
| --- | --- | --- |
| 40 宽的 GameIcon，三个 Context 分别给 `iconRadius` 传 0、0.22、0.5 | 主题值不同，三次都绑定同一个 `icon-mask.tga`，都铺满图标 | [声明](../Runtime/Styles/Theme.lua) · [绘制](../Runtime/Widgets/Components.lua) |
| 设置 `switchRadius=4` 并创建 Check | 主题值为 4，实际轨道 Panel 半径仍为 13 | [声明](../Runtime/Styles/Theme.lua) · [开关](../Runtime/Widgets/Components.lua) |
| 普通 Field 只将 `recipes.field.base.surface.radius` 改为 12，随后聚焦 | 底面半径 12，聚焦外层 4、内层 3。聚焦时会切换可见层 | [配方](../Runtime/Styles/Styles.lua) · [聚焦绘制](../Runtime/Widgets/Components.lua) |
| 设 `fieldRadius=10, fieldRing=3`，聚焦 Field 并打开 ChoiceTrigger | Field 内缩 3、内半径 7。Choice 内缩 1、内半径 9。两个控件有不同的边框规则 | [Field](../Runtime/Widgets/Components.lua) · [Choice](../Runtime/Widgets/Components.lua) |
| 200 × 50 的父框上创建半径 0 的 Panel、半径 8 的 Shadow | 前者仍创建 7 张 Texture，后者创建 9 张并选用 `shadow-12.tga` | [Panel](../Runtime/Widgets/Components.lua) · [Shadow](../Runtime/Widgets/Components.lua) |

这些结果说明样式配置、各状态的绘制参数、素材选择需要联动。7 张纹理指对象数，不能据此推算 7 次 GPU 绘制。已有 [native_border_rounding](../tests/native_border_rounding.lua) 测的是借用原生输入框时薄边框的浮点误差，未覆盖上述半径变化。

### 重跑核心探针

在仓库根目录将下段交给 Lua 5.1。只用于离线诊断，其中的内部字段不可用于消费插件。

```lua
local S = dofile("tests/stubs.lua")
S.Install()
local ui = dofile("docs/experiments/v1.lua")
local function size(t)
    local n = 0
    for _ in pairs(t) do n = n + 1 end
    return n
end
print(size(ui:GetThemeSchema()), size(ui:GetColorSchema()),
      size(ui.Utilities), size(ui.ComponentRecipes))
for _, radius in ipairs({0, .22, .5}) do
    local ctx = ui:CreateContext({
        theme = {iconRadius=radius, fieldRadius=10, fieldRing=3},
        reducedMotion = true,
    })
    local C = ctx.C
    local icon = C.GameIcon(UIParent, 40)
    local field = C.Field(UIParent, 180, 44)
    local choice = C.ChoiceTrigger(UIParent, 180, function() end)
    field:SetFocused(true, false)
    choice:SetExpanded(true)
    print(ctx:GetToken("iconRadius"), icon.mask:GetTexture(),
          field.inner.inset, choice.focusInner.inset)
end
local ctx = ui:CreateContext({
    recipes = {field={base={surface={radius=12}}}},
    reducedMotion = true,
})
local field = ctx.C.Field(UIParent, 180, 44)
field:SetFocused(true, false)
print(field.fill.radius, field.focus.radius, field.inner.radius)
local switchUI = ui:CreateContext({theme={switchRadius=4}})
local toggle = switchUI.C.Check(UIParent, "Demo", function() end)
print(switchUI:GetToken("switchRadius"), toggle.track.bg.radius)
```

## 3. 性能和回归

当时 README 的 10 条离线命令均成功退出，现行命令见[仓库与验证](../README.md#仓库与验证)，各脚本报告合计 3,047 项断言或检查。未按用例去重。

| 脚本 | 检查数 | 脚本 | 检查数 |
| --- | ---: | --- | ---: |
| [run](../tests/run.lua) | 1,738 | [icon_style_ownership](../tests/icon_style_ownership.lua) | 94 |
| [flex_layouts](../tests/flex_layouts.lua) | 113 | [flex_recursive_prepare](../tests/flex_recursive_prepare.lua) | 43 |
| [responsive](../tests/responsive.lua) | 81 | [fixed_context_values](../tests/fixed_context_values.lua) | 19 |
| [flow_list](../tests/flow_list.lua) | 776 | [list_memory](../tests/list_memory.lua) | 50 |
| [list_changed_keys](../tests/list_changed_keys.lua) | 26 | [native_reacquire](../tests/native_reacquire.lua) | 107 |

### 列表的复用效果

固定数据键 1 到 10,000，视口 344 × 400，行距 40，关闭动画，不设 `rowElementKey`，复用同一个 render。初始池 12 行，首次 render 11 次，随后传 `{[6]=true}` 回调 1 次，传 `{}` 回调 0 次。初始替身 Texture 有 60 个。连续 100 次滚动并选中后为 116 个，继续 100 次仍为 116 个，第二轮新增原生替身总数 0。隐藏后 Motion 任务数 0。

重跑时接在上一个代码块后。数字含延后创建的选中底层，首次交互和热身后的稳定成本分开记录。

```lua
local owner = ui:CreateContext({reducedMotion=true})
local host = CreateFrame("Frame", nil, UIParent)
host:SetSize(400, 500)
local start = #S.nodes
local list = owner.C.List(host, 344, 400, 40)
local keys, calls = {}, 0
for i=1,10000 do keys[i] = i end
local function render(row, key)
    calls = calls + 1
    owner:SetText(row.title, tostring(key))
end
local function stats()
    local tex = 0
    for i=start+1,#S.nodes do
        if S.nodes[i]:GetObjectType() == "Texture" then tex = tex + 1 end
    end
    print(#list.rows, calls, tex, #S.nodes-start)
    calls = 0
end
list:SetItems(keys, render)
stats()
list:SetItems(keys, render, {[6]=true})
stats()
list:SetItems(keys, render, {})
stats()
for i=1,200 do
    list:SetPixelOffset(i*40, false)
    list:Select(i+3, false)
    if i%100 == 0 then stats() end
end
owner:Hide()
print(owner.Motion:Count())
```

### 动画改目标的分配

跑 `lua tests/style_feedback_cost.lua HEAD`，HEAD 与工作区是同一份运行代码。每组预热 100 次，关闭 GC 后累计 10,000 次，原生写入由替身模拟。[测试](../tests/style_feedback_cost.lua#L22)中，稳定动画推进和即时颜色更新均为 0.000 KiB，频繁切换颜色目标并推进动画累计 4,570.313 KiB，约每次 468 字节。[颜色过渡](../Runtime/Core/Motion.lua)每次开始新过渡都构造临时表和回调，适合作为优化实验。该数字是未回收的累计分配量，不能推断常驻泄漏或实际掉帧。

## 4. 六条客户端源码线

用 `lycheedev products` 取候选 Interface，再以 `lycheedev source validate --addon . --product <产品> --flow` 检查独立开发清单。每条线均解析到 12 个文件。表中列出对应的客户端 UI 源码快照，便于分清同名 API 的版本。

| 产品 | 本次工具列出的候选 Interface | 快照提交 | 独立开发 TOC 的检查结果 |
| --- | --- | --- | --- |
| 正式服 retail | 120107、120105、120100 | `1b7e7107d1f403ecbffa334516e711861f8eb15e` | 默认集合包含 120105，显式指定 `--interface 120107` 时不匹配 |
| 无限服 forever | 16001 | `2b3f09328bec9bc7ccc08aa3a15090d0307d86ac` | Interface 不匹配 |
| 怀旧服 classic | 50504 | `ed79d945e8ae1d939ff3823170436f665a317092` | Interface 不匹配 |
| 经典旧世 classic-era | 11509 | `7ad9be457306c17e91c6a4dac64a4c118342c41d` | Interface 不匹配 |
| 周年服 anniversary | 20506 | `2e34082919ba93651ecc0ff0e485c4b51b924307` | Interface 不匹配 |
| 时光服 titan | 38002 | `921149ecd55f8bf93e090e93d548772b0ba1783f` | Interface 不匹配 |

[开发清单](../LycheeUI.toc#L1)只声明 120105。消费插件按自己的 TOC 加载 [embeds.xml](../embeds.xml)，开发清单不匹配不代表嵌入版加载失败。六条静态分析均提示 `limited=true`、65 个未知边界。所有线对默认字体有未解析全局提示，后四条另提示 `IsMouseButtonDown`、`GetPhysicalScreenSize`。这些分支的暴雪 Lua 源码里也能搜到调用，需分别实测拖动和像素缩放。工具未找到声明并不能证明运行时缺失。

本次查询在六条线上都找到 `CooldownFrame_SetDisplayAsPercentage`、`CreateMaskTexture` 与 `SetCooldownFromDurationObject` 的定义或生成文档。前者有普通数值运算。正式服快照的 `FrameAPICooldownDocumentation.lua` 第 307 行起，对最后一个方法标注 `IsProtectedFunction=true` 和 `SecretArguments="AllowedWhenUntainted"`。使用前仍须确认调用环境和输入条件。[暴雪对受限战斗数据的说明](https://worldofwarcraft.blizzard.com/en-us/news/24246290/combat-philosophy-and-addon-disarmament-in-midnight)解释了显示权限和数据分析权限的区别。

## 5. 同一工作区内的消费方

以下路径相对各插件所在的开发目录。版本号来自各自副本的 `Core.lua` 第 2 行。

| 消费方 | 自带 Interface / 库排序号 | 可提取的共性，保留原业务 |
| --- | --- | --- |
| LycheeGroup | 120107 / 10002 | `LycheeGroup/addon/LycheeGroup_UI/Find.lua:788` 快捷筛选，`Tooltip.lua:742` 队伍分组，`Settings.lua:420` 短提示 |
| LycheeGroupForever | 16001 / 10002 | `LycheeGroupForever/addon/LycheeGroupForever_UI/Find/FilterDrawer.lua:35` 筛选抽屉，`Members.lua:246` 成员视图 |
| LycheeTalent | 120107 / 10001 | `Lychee Talent/addon/LycheeTalent/UI.lua:49` 滚动条，76 行起的多行输入及 103 行起的方案浮层 |
| TAP | 120105 / 10001 | `TAP/addon/TAP/View/OwnedViews.lua:108` 资源分段和 201 行起的冷却图标，`TAP_Editor/Inspector.lua:148` 配色编辑会话 |

两个组队项目各自的 `*_UI/Media` 目录里有 23 个同名 TGA，其中 21 对 SHA-256 相同。两张成员圆形边框及遮罩各有差异，应先比对设计和授权。重复项包含署名、品牌、阵营等内容，不能直接整包挪进通用库。
