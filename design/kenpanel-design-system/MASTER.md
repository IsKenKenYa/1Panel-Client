# KenPanel 跨平台设计系统总纲（MASTER）

> 适用范围：KenPanel（Open1PanelApp）全平台客户端，涵盖 **Android / Linux / Web（MDUI3 Expressive）**、**Apple iOS / iPadOS / macOS（Liquid Glass）**、**Windows（WinUI 3 Fluent 2）** 与 **HarmonyOS（沉浸光感 / 光场）**。
> 唯一交互式设计系统预览入口：`design/kenpanel-design-system/index.html`。

## 1. 设计哲学与核心原则

1. **工具中性，数据为先**：KenPanel 是面向 1Panel 与 DPanel 的专业服务器运维工具。界面默认使用低彩度中性色（`#757575` 种子生成的 Neutral 阶梯），强调色优先跟随系统动态色或用户自定义选择，避免喧宾夺主的高饱和装饰色与紫罗兰渐变背景。
2. **语义颜色携带信号**：资源状态与健康度严格遵循 `lib/core/theme/metric_colors.dart` 阈值：
   - 健康（`< 60%`）：`#16A34A`（Success）
   - 警示（`60% - 84%`）：`#F59E0B`（Warning）
   - 危险（`>= 85%`）：`#DC2626`（Danger）
   - 小号指标文字按明暗模式与 `onSurface` 混合（浅色 65%、深色 55%），保证正文与指标文字对比度达到 WCAG 2.2 AA（`>= 4.5:1`）。
3. **单一业务核心，原生平台体验**：所有平台共享同一套 Dart 状态、服务、仓库与 1Panel V2 / DPanel 数据模型，仅在表现层（导航容器、表面材质、圆角、字阶、交互手势与动效曲线）适配平台原生规范。
4. **单帧响应与克制动效**：点击、切换、面板加载必须在单帧（16ms）内给出明确反馈。全面尊重 `prefers-reduced-motion`（以及应用内 `reduceMotion` 设置），关闭位移动画时直接呈现终态。

## 2. 四大平台设计语言与硬边界

| 维度 | Android / Linux / Web (`MDUI3 Expressive`) | Apple iOS / iPadOS / macOS (`Liquid Glass`) | Windows (`WinUI 3 Fluent 2`) | HarmonyOS (`沉浸光感 / 光场`) |
| --- | --- | --- | --- | --- |
| 表面与材质 | Border-Only 零投影 + M3 Tonal Surface（浅色灰底白卡，深色逐级提亮） | **Glass is a Platter, Not a Wrapper**：仅浮动导航栏、底栏胶囊、工具栏、Sheet、Dialog 使用折射玻璃；所有滚动内容卡与列表使用 `solid` 实体表面，禁止玻璃嵌套玻璃 | **生命周期材质分离**：长驻主窗口与侧栏用 Mica；瞬态轻触即闭浮层（Flyout / Context Menu / Dialog）用 Acrylic | 系统微透导航层 + 实体高可读内容卡 + 克制的环境微光边缘高光（禁止高饱和外发光阴影） |
| 圆角体系 | `sm 10px` / `md 14px` / `lg 20px` / `xl 28px` / 按钮 `9999px` 胶囊 | `sm 10px` / `md 16px` / `lg 22px` / 屏幕边界使用 `ConcentricRectangle` / 按钮 `9999px` | `sm 4px`（控件与按钮） / `md 8px`（卡片、Expander、ContentDialog） | `sm 10px` / `md 16px` / `lg 20px` / `xl 24px` 连续曲率 Squircle / 按钮 `9999px` |
| 主导航架构 | Compact 底部 `NavigationBar`（≤5 项）→ Medium `NavigationRail`（80px）→ Expanded 侧栏（248px） | Compact 悬浮胶囊 `GlassTabBar.bottom` → Medium/Expanded `NavigationSplitView`（260px） | `NavigationView`（48px LeftCompact ↔ 272px LeftExpanded）+ 顶部 `CommandBar` + `BreadcrumbBar` | Compact 悬浮 `TabBar`（56px）→ 平板/桌面自适应侧栏（256px）与 4/8/12 栏栅格 |
| 选中态特征 | 胶囊 Tonal Indicator（`secondaryContainer`） | 液态胶囊高光选中态 + SF 图标层级切换 | 左侧 `3px` 垂直强调色指示条 + 极浅填充 | 微光强调底色 + 胶囊圆角高亮 |
| 动效曲线 | `cubic-bezier(0.2, 0, 0, 1)`，150ms / 240ms | iOS Spring `cubic-bezier(0.22, 1, 0.36, 1)`，180ms / 320ms | Fluent Decelerate `cubic-bezier(0, 0, 0, 1)`，150ms / 220ms | HarmonyOS Spring `cubic-bezier(0.25, 1, 0.5, 1)`，180ms / 280ms |
| 字体族 | `Inter`, `Noto Sans SC`, `system-ui` / `JetBrains Mono` | `-apple-system`, `SF Pro Text`, `SF Pro Display` / `SF Mono` | `Segoe UI Variable`, `Segoe UI` / `Cascadia Code` | `HarmonyOS Sans`, `Noto Sans SC` / `HarmonyOS Sans Mono` |
| 官方原生图标库 | **Material Symbols Rounded**（`Symbols.*_rounded` / `Icons.*`） | **SF Symbols 6**（`Image(systemName:)` / Hierarchical 渲染） | **Segoe Fluent Icons / Fluent System Icons**（`FontIcon` / `SymbolIcon`） | **HarmonyOS Symbol 2.1**（`SymbolGlyph($r('sys.symbol.*'))`） |
| 最小触控目标 | `48×48dp`（桌面紧凑模式 `>= 44px`） | `44×44pt`（所有可点击元素严格满足） | `36px` 桌面指针控件 / `44px` 触控模式 | `48×48vp` |

## 3. 三层表面架构

所有平台统一遵守三层视觉深度，确保深浅模式层级清晰、边界可辨：

1. **Page Canvas（页面画布）**：最低层级，承载滚动区域。浅色模式使用柔和灰底（如 `#F1F3F5` / `#F2F2F7` / `#F3F3F3`），深色模式使用深石墨底（`#111315` / `#0E0F12` / `#1C1C1E`）。
2. **Content Card（内容容器）**：承载运维指标、列表行、表格与表单。浅色模式为纯白 `#FFFFFF` 配 1px 低对比度边界；深色模式为逐级抬升的深灰容器，保证文字对比度 `>= 4.5:1`。
3. **Float & Chrome（浮动导航与浮层）**：侧栏、底栏、工具栏、弹窗、抽屉与菜单。Apple 轨道使用 Liquid Glass，Windows 轨道按长驻/瞬态分别使用 Mica/Acrylic，MDUI3 使用高位 Tonal Container，HarmonyOS 使用微透光感层。

## 4. 三层用户反馈规范

严格对齐仓库 `AGENTS.md` 中的三层反馈机制：

- **L1 瞬态反馈（Toast / SnackBar / InfoBar）**：用于保存、启停容器、复制、删除完成等短期结果，最长 120 字符，支持操作撤销或查看详情。
- **L2 首屏阻塞失败（ModuleErrorState）**：无缓存数据且首次加载失败时展示居中错误卡片，说明原因并提供「重试」与「检查连接」操作；Apple 轨道优先使用原生 `ContentUnavailableView`。
- **L3 缓存数据刷新失败（PartialErrorToast）**：列表或仪表板已有缓存数据时刷新失败，保留现有内容并通过非阻塞顶部/底部提示条告知错误与重试入口，严禁覆盖既有数据。

## 5. 覆盖的 12 个主流业务页面

1. **服务器列表（Servers）**：多机集群分组、1Panel / DPanel 面板标识、在线健康度、筛选搜索与新增连接。
2. **服务器概览仪表板（Dashboard）**：CPU / 内存 / 磁盘 / 网络健康卡片、实时负载趋势折线图、容器与网站状态摘要、Top 进程与审计活动流。
3. **容器管理（Containers）**：容器 / 镜像 / 编排 / 网络子导航、运行状态筛选、批量多选操作栏与容器实时日志抽屉。
4. **文件管理器（Files）**：路径面包屑、列表/网格切换、Unix 权限与大小/时间、上传/新建与代码预览抽屉。
5. **网站管理（Websites）**：域名与运行类型、SSL 证书状态与剩余天数、访问统计与快速启停。
6. **应用商店（Apps）**：已安装与商店目录切换、分类过滤、版本更新徽章与安装配置弹窗。
7. **数据库管理（Databases）**：MySQL / PostgreSQL / Redis 分类切换、体积与连接数、一键备份与连接管理。
8. **AI / Ollama / MCP（AI Studio）**：GPU 温度、显存与算力监控、Ollama 模型运行态管理、MCP Server 与 Agent 配置。
9. **终端模拟器（Terminal）**：多会话标签、高对比度等宽命令行、快捷指令条与字号调节。
10. **防火墙与安全（Firewall）**：防火墙总开关、端口与 IP 规则列表、允许/拒绝策略与新增规则表单。
11. **进程与日志中心（Monitoring & Logs）**：可排序进程表与结束二次确认、系统/应用/安全日志级别筛选与实时跟踪。
12. **备份、登录引导与设置（Settings & Backups & Onboarding）**：外观动态色、渲染轨道选择、MFA 与应用锁、备份记录以及首次连接引导表单。

## 6. 工程实现守则摘要

- **SwiftUI（iOS 26/27 & macOS 26）**：优先 `NavigationSplitView` / `NavigationStack` 与 `.navigationDestination(for:)`；使用 `@Observable` 与按字段拆分视图；多个玻璃元素放进 `GlassEffectContainer`，`.glassEffect(...)` 置于布局修饰符之后并配 `#available` 回退；严禁 `UIScreen.main`，自适应窗口使用 `ViewThatFits` / `containerRelativeFrame()`；列表 `ForEach` 使用稳定唯一 `id`，空状态用 `ContentUnavailableView`，表单项用 `LabeledContent`。
- **Flutter（MDUI3 & `liquid_glass_widgets`）**：统一经 `AppDesignTokens`、`AppTheme`、`metricHealthColor` 与 `accessibleMetricTextColor` 取色；使用 `GlassScaffold`、`GlassTabBar.bottom`、`GlassGroupedSection(surfaceStyle: GlassSurfaceStyle.solid)`，禁止在 `glass` 容器中嵌套 `GlassButton` 或 `GlassChip`。
- **WinUI 3**：主窗口用 `MicaBackdrop`，瞬态浮层用 `AcrylicInAppFillColorDefaultBrush`，主导航用 `NavigationView` 并处理 `BackRequested`，对话框用 `ContentDialog`。
- **HarmonyOS ArkUI**：业务核心复用 Dart 通道，原生页承接 ArkUI 呈现与 API 26 系统沉浸材质，遵守 `4/8/12` 栅格与 `48vp` 触控底线。

## 7. 无障碍与视觉验收清单

- 正文与次要文本在浅色与深色模式下对比度均 `>= 4.5:1`，大字号与图形边界 `>= 3:1`。
- 禁止使用 Emoji 充当功能图标；装饰性 SVG 标注 `aria-hidden="true"`，纯图标按钮提供明确 `aria-label`。
- 所有交互元素具备清晰的 `:focus-visible` 焦点环，且键盘 Tab 顺序与视觉顺序一致，不被固定栏遮挡。
- 状态反馈不仅依赖颜色，同时提供图标、文字或数值标签。
- 390px / 820px / 1280px 三个断点下均无横向滚动条、无文字重叠、无裁切。
