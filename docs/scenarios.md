# 24 类插件场景 · Reusable patterns

从正式服和无限服的常见插件使用方式中归纳出 24 类需求。两条线的模块集合不同。以下是复用建议。库只处理界面和普通数据，不依赖示例产品、Boss 模块或战斗规则。实际入口可在[组件与画面索引](emulator.md)按名称查找。

These 24 patterns cover recurring interface work. The host owns permissions, business logic, persistence, assets and client-specific data. The library has no dependency on the products used to identify these patterns.

| 场景 · Scenario | 可用组合 · Library | 留给插件 · Host |
| --- | --- | --- |
| 基础窗口 · Core | Panel + Shadow + Draggable + Snap + CommandPalette | 窗口持久化、跨模块搜索源 |
| 动作条 · Action bars | ActionSlot + IconStrip + Glow | 受保护按钮和按键执行 |
| 缺失提醒 · Buff reminders | IconSlot + TimerIcon + NotificationQueue | 检测、去重条件与提醒策略 |
| 背包 · Bags | VirtualGrid + Badge + ChipGroup | 容器数据、物品操作 |
| 原生界面 · Native skins | NativeFrame + NativeButton + NativeInput | 可接管的对象、战斗限制 |
| 聊天 · Chat | Tabs + Badge + LogView + Edit | 频道、消息过滤、发送 |
| 冷却 · Cooldowns | CooldownOverlay + IconStrip + TimerBar | 技能来源、可见性与触发 |
| 统计 · Meters | DataTable + Meter + Popover | 排名、计分和事件合并 |
| 紧凑数据条 · Data bars | Row + Stat + Delta + ProgressBar | 更新频率、数值格式 |
| 多版本提醒 · Client features | Client Gate + TimerStack + NotificationQueue | 各客户端功能与数据差异 |
| 好友 · Friends | VirtualList + Avatar + BadgeGroup | 社交数据、邀请操作 |
| 组队 · Group finder | VirtualList + IconStrip + SearchBox + MultiSelect | 职责缺口、申请和筛选规则 |
| 多语言 · Localization | Text + MeasureText + Row + Column | 本地化文案、复数和翻译 |
| 小地图 · Minimap | IconButton + Popover + RadialLayout | 地图坐标、停靠与入口 |
| 副本计时 · Encounter timing | TimerSet + TimerStack + EventTimeline | 时间来源、Boss 和阶段判断 |
| 姓名板 · Nameplates | Meter + IconStrip + Glow | 生命周期、单位绑定和权限 |
| 参数配置 · Settings | ColorWheel + GradientPicker + ReorderList + KeyRecorder | 存档、预览确认、撤销和绑定 |
| 临时提示 · Notifications | Notice + StateView + NotificationQueue | 提示来源与操作授权 |
| 任务追踪 · Objectives | Tree + Disclosure + ProgressBar + TimerBar | 目标拆分、任务完成条件 |
| 环形菜单 · Quick actions | Popover + RadialLayout + IconButton | 快捷操作和嵌套选择 |
| 团队框架 · Raid frames | VirtualGrid + Meter + Badge + IconStrip | 团队数据、驱散和安全操作 |
| 资源 · Resources | SegmentedBar + Meter + ProgressRing | 职业资源、分段门槛 |
| 分配与投票 · Voting | DataTable + Choice + ConfirmDialog + Edit | 候选、网络同步、投票和权限 |
| 单位框架 · Unit frames | Avatar + Meter + TimerBar + IconSlot | 单位状态、施法和受限值处理 |

## 选型 · What changed

1. **沿用**。基础容器、表单、文字、图集、窗口、原生适配、表格、树、静态区间图和虚拟网格继续使用原有入口。适合展示应用特有流程时，优先组合这些控件。
2. **扩展**。图标槽和图标组增加角标、冷却、发光、方向与溢出。数值增加预测、吸收、多刻度、分段阈值和样本局部重绘。列表增加固定行换绑与按键更新。徽章增加色调、外观、图标和计数。
3. **新增**。使用 `ui:CreateTimerSet()` 获得共享时间模型。配合 [TimerStack、EventTimeline](timers.md) 处理排序、避让与暂停。加入[通用轮廓光效](glow.md)、[徽章组](badges.md)、[取色盘、渐变、搜索多选、按键录入、重排、吸附、径向布局、浮层与通知](settings.md)。[工具类](styles.md)支持复合状态、父组与容器条件。
4. **宿主边界**。队伍缺人时可把一个职责槽临时去色。补位后恢复原色。具体图片由宿主传入，品牌图和业务插画留在独立插件。用 `Tag` 展示状态，用 `ChipGroup` 收集选择。`Timeline` 展示区间，`EventTimeline` 展示移动事件。

Start with the [runnable sample](../examples/quickstart.lua) or the [gallery](../examples/LycheeGallery). Reuse existing primitives for domain workflows. Individual icon and meter layers, thresholds, counters and partial updates are extensions. Shared clocks, moving event tracks, edge feedback, wrapping badge groups, color controls and overlays are reusable additions. The host decides which events to display and which values may be computed.
