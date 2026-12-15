# KenPanel 跨平台设计系统总纲（MASTER）

> 适用范围：KenPanel（Open1PanelApp）全平台客户端，涵盖 **Android / Linux / Web（MDUI3 Expressive）**、**Apple iOS / iPadOS / macOS（Liquid Glass）**、**Windows（WinUI 3 Fluent 2）** 与 **HarmonyOS（沉浸光感 / 光场）**。
> 交互式预览入口：`design/kenpanel-design-system/index.html`（可直接用浏览器打开，无外部网络依赖）。
> 信息架构与模块取值以应用源码为准：`lib/shared/shell/models/client_module.dart`、`lib/features/shell/widgets/mobile_more_modules_drawer.dart`、`lib/core/theme/app_design_tokens.dart`。

## 1. 设计原则

1. **工具中性，数据为先**：主强调色默认取 `AppDesignTokens.seedColor`（`#757575`）生成的中性阶梯，优先跟随系统动态色或用户选色；页面背景不使用高饱和渐变。
2. **语义颜色携带信号**：资源健康度遵循 `lib/core/theme/metric_colors.dart`：
   - 健康（`< 60%`）：`#16A34A`
   - 警示（`60% - 84%`）：`#F59E0B`
   - 危险（`>= 85%`）：`#DC2626`
   - 小号指标文字按明暗模式与 `onSurface` 混合（浅色 65%、深色 55%），对比度达到 WCAG 2.2 AA（`>= 4.5:1`）。
3. **模块语义色只用于徽标**：模块入口徽标沿用 `ClientModule.accentColor` 与 `SectionEntryIconBadge`（语义色 12% 底色，深色 18%；前景向正文色混合 25%，深色 50%）。主强调色与模块语义色互不替代。
4. **单一业务核心，原生平台体验**：所有平台共享同一套 Dart 状态、服务、仓库与数据模型，只在表现层（导航容器、材质、圆角、字阶、图标、手势与动效）适配平台规范。
5. **单帧响应与克制动效**：点击、切换与面板加载在 16ms 内给出反馈；尊重 `prefers-reduced-motion` 与应用内 `reduceMotion`，关闭动效时直接呈现终态。

## 2. 四大平台设计语言

| 维度 | Android / Linux / Web（MDUI3） | Apple（Liquid Glass） | Windows（Fluent 2） | HarmonyOS（沉浸光感） |
| --- | --- | --- | --- | --- |
| 表面与材质 | Border-Only 零投影 + M3 Tonal Surface（浅色灰底白卡，深色逐级提亮） | 玻璃只用于浮动导航、底栏胶囊、工具栏、Sheet、Dialog；滚动内容卡与列表使用 `solid` 实体表面，禁止玻璃嵌套玻璃 | 长驻主窗口与侧栏用 Mica；瞬态浮层（Flyout、菜单、ContentDialog）用 Acrylic | 微透导航层 + 实体内容卡 + 克制的边缘高光 |
| 圆角 | `10 / 14 / 20 / 28px`，按钮胶囊 | `10 / 16 / 22 / 28px`，屏幕边界用 `ConcentricRectangle`，按钮胶囊 | 控件 `4px` / 输入 `6px` / 卡片与弹窗 `8px` | `10 / 16 / 22 / 24px` 连续曲率，按钮胶囊 |
| 手机导航 | 底栏：服务器 + 两个底部标签（默认文件、容器）+ 设置；顶栏菜单按钮打开左侧「更多」抽屉 | 同一组底栏放进悬浮胶囊 `GlassTabBar.bottom`；页面使用大标题 | 触控模式沿用底栏结构 | 悬浮底栏 + 页面大标题 |
| 平板与桌面导航 | `NavigationRail` → 侧栏（功能模块 + 系统控制） | `NavigationSplitView` 侧栏 | `NavigationView` + 面包屑 + `CommandBar` 文字命令 | 自适应侧栏 + 4/8/12 栅格 |
| 页面主操作 | 手机端悬浮操作按钮（圆角方形） | 工具栏按钮 | `CommandBar` 主按钮 | 手机端悬浮操作按钮（圆形） |
| 选中态 | Tonal 胶囊指示器 + 实心图标 | 液态胶囊高光 + 实心符号 | 左侧 `3px` 强调色指示条 + 实心图标 | 浅强调底色 + 实心符号 |
| 动效 | `cubic-bezier(0.2, 0, 0, 1)`，150 / 240ms | `cubic-bezier(0.22, 1, 0.36, 1)`，180 / 320ms | `cubic-bezier(0, 0, 0, 1)`，150 / 220ms | `cubic-bezier(0.25, 1, 0.5, 1)`，180 / 280ms |
| 字体 | `Inter`、`Noto Sans SC` / `JetBrains Mono` | `-apple-system`、`SF Pro` / `SF Mono` | `Segoe UI Variable` / `Cascadia Code` | `HarmonyOS Sans` / `HarmonyOS Sans Mono` |
| 系统图标 | Material Symbols（Flutter `Icons.*_outlined`，选中用实心） | SF Symbols（`Image(systemName:)`） | Segoe Fluent Icons（`FontIcon Glyph`） | HarmonyOS Symbol（`SymbolGlyph($r('sys.symbol.*'))`） |
| 最小触控目标 | `48×48dp`（桌面紧凑 `>= 44px`） | `44×44pt` | 指针 `36px` / 触控 `44px` | `48×48vp` |

## 3. 图标系统

- **单一来源**：`icons/manifest.json` 为每个语义图标登记四个平台的系统符号名。新增图标只修改清单，再执行构建工具。
- **构建**：`npm pack @material-symbols/svg-400 @fluentui/svg-icons` 解压后执行 `node tools/build-icons.mjs --material <dir> --fluent <dir>`，生成 `scripts/icon-assets.js`。清单中任何名字在官方包里不存在时构建直接失败。
- **预览来源**：

| 平台 | 网页预览 | 真机运行 |
| --- | --- | --- |
| MDUI3 | Material Symbols Outlined 官方 SVG（Apache-2.0） | Flutter 内置 Material Icons |
| Windows | Fluent UI System Icons 官方 SVG（MIT，与 Segoe Fluent Icons 同一设计家族） | 系统 Segoe Fluent Icons 字体，码点核对自 Microsoft Learn |
| Apple | Material Symbols Rounded 示意图形 | 系统 SF Symbols；SF Symbols 许可证只允许在 Apple 平台使用，不能嵌入网页 |
| HarmonyOS | Material Symbols Rounded 示意图形 | 系统 HarmonyOS Symbol；符号名核对自 `hmsymbol-map.json` v2.1 |

- 许可证文本位于 `icons/licenses/`。对照矩阵位于预览页「原生工程映射」。

## 4. 三层表面

1. **页面画布**：滚动区域底色。浅色为柔和灰底，深色为深石墨底。
2. **内容容器**：指标、列表、表格与表单。浅色为白色加 1px 低对比度边框；深色逐级提亮，文字对比度 `>= 4.5:1`。
3. **浮动导航与浮层**：侧栏、底栏、工具栏、弹窗、抽屉与菜单。Apple 用 Liquid Glass，Windows 按长驻或瞬态分别用 Mica 或 Acrylic，MDUI3 用高位 Tonal 容器，HarmonyOS 用微透层。

## 5. 三层用户反馈

对应仓库 `AGENTS.md`「用户反馈规范」：

- **L1 瞬态反馈**（`SnackBarUtils`）：保存、启停、复制、删除完成等结果，最长 120 字符。
- **L2 首屏阻塞失败**（`ModuleErrorStateWidget`）：无缓存且首次加载失败时显示居中错误卡片，提供「重试」与「切换服务器」；Apple 轨道使用 `ContentUnavailableView`。
- **L3 缓存刷新失败**（`PartialErrorToastListener`）：保留已有数据，用非阻塞提示条说明错误并提供重试。

## 6. 信息架构与页面

### 功能模块（`ClientModule`）

| 模块 | 标签 | Material 图标 | 模块语义色 |
| --- | --- | --- | --- |
| servers | 服务器 | `dns` | `#2563EB` |
| files | 文件 | `folder_open` | `#2563EB` |
| containers | 容器管理 | `inventory_2` | `#0891B2` |
| apps | 应用管理 | `grid_view` | `#4F46E5` |
| websites | 网站管理（实验） | `public` | `#16A34A` |
| ai | AI（实验） | `psychology` | `#7C3AED` |
| vm | 虚拟机 | `computer` | `#0D9488` |
| verification | 安全 | `shield` | `#DC2626` |
| settings | 设置 | `settings` | `#475569` |

### 系统控制（「更多」抽屉与服务器详情）

| 模块 | 标签 | Material 图标 | 模块语义色 |
| --- | --- | --- | --- |
| dashboard | 仪表盘 | `dashboard` | `#16A34A` |
| operations | 运维中心 | `space_dashboard` | `#0EA5E9` |
| databases | 数据库 | `storage` | `#EA580C` |
| alert | 告警中心 | `notifications_active` | `#D97706` |
| firewall | 防火墙 | `shield` | `#DC2626` |
| terminal | 终端 | `terminal` | `#64748B` |
| monitoring | 监控 | `monitor_heart` | `#0D9488` |
| openresty | OpenResty | `tune` | `#0D9488` |

系统设置入口沿用 `settings` 的 `#475569`。上表与 `ClientModule` 表的 17 个模块语义色与 `tokens.json` 的 `color.module` 一一对应，`check_design_tokens` 双向核对。

### 「更多」抽屉结构

服务器卡片（点击切换服务器）→ 底部标签（可自定义）→ 功能模块 → 系统控制 → 底部「服务器 / 设置」按钮。

### 预览页覆盖的页面

服务器、仪表盘、容器管理、文件、网站管理、应用管理、数据库、AI、虚拟机、安全、终端、防火墙、监控、设置（含备份与节点引导），以及基础令牌、组件反馈、原生工程映射三个规范页。

## 7. 工程实现守则

- **SwiftUI**：使用 `NavigationSplitView` / `NavigationStack` 与 `.navigationDestination(for:)`；`@Observable` 并按字段拆分视图；多个玻璃元素放进 `GlassEffectContainer`，`.glassEffect(...)` 放在布局修饰符之后并配 `#available` 回退；不使用 `UIScreen.main`；`ForEach` 使用稳定 `id`；空状态用 `ContentUnavailableView`。
- **Flutter**：经 `AppDesignTokens`、`AppTheme`、`metricHealthColor`、`accessibleMetricTextColor` 取值；玻璃模式使用 `GlassTabBar.bottom` 与 `GlassGroupedSection(surfaceStyle: GlassSurfaceStyle.solid)`，禁止在 `glass` 容器中嵌套 `GlassButton` 或 `GlassChip`。
- **WinUI 3**：主窗口 `MicaBackdrop`，瞬态浮层 Acrylic；`NavigationView` 处理 `BackRequested`；导航图标使用 `FontIcon` 与清单中的 Segoe 码点；对话框用 `ContentDialog`。
- **HarmonyOS ArkUI**：业务核心复用 Dart 通道；导航层使用 API 26 系统材质；图标使用 `SymbolGlyph` 与清单中的符号名；遵守 4/8/12 栅格与 `48vp` 触控底线。

## 8. 无障碍与验收

- 正文与次要文本在浅色与深色模式下对比度 `>= 4.5:1`，图形边界 `>= 3:1`。
- 不用 Emoji 充当功能图标；装饰性图标标注 `aria-hidden="true"`，纯图标按钮提供 `aria-label`。
- 交互元素具备 `:focus-visible` 焦点环，Tab 顺序与视觉顺序一致。
- 状态不只依赖颜色，同时提供图标、文字或数值。
- 手机视口下底栏、悬浮操作按钮与列表操作的触控高度不低于平台最小值。
- 390 / 820 / 1280px 下无横向滚动、无文字重叠、无裁切。
