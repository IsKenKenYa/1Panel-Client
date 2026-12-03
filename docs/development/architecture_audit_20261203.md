# KenPanel 项目全景与架构体检报告

> 记录日期：2026-12-03
> 审查对象：`/Volumes/FanXiangMac/MyOpenSource/Open1PanelApp`，分支 `dev-v2`，HEAD `f926b2ee`
> 审查方式：只读静态审查。未修改业务代码，未运行构建、测试与代码生成。
> 配套文档：[架构地图与数据流](architecture_map.md)、[治理任务池](governance_backlog.md)、[文档体系现状](documentation_map.md)

## 0. 这份文档怎么读

这份文档的目标，是让你在较短时间内重新建立对项目的完整认知：它现在是什么、由哪些部分组成、哪些地方已经做得不错、哪些地方正在制造隐性成本、下一步先动哪里。

建议阅读顺序：

1. 先读第 1、2 章，建立“项目规模与当前状态”的整体印象。
2. 再读第 3 章与配套的架构地图，理解一次操作如何穿过各层。
3. 第 4、5 章是核心内容：健康度判断与问题清单。每个问题都给出代码位置；读不懂的技术名词可以在第 9 章查。
4. 第 6、7 章给出目标形态与治理路线。第 8 章列出需要你决定的事项。

文档里的“当前”指 HEAD 提交与工作区现状；“台账”指 `docs/development/modules/阶段总计划.md`。涉及数字时，我会说明统计方式，避免把不同范围的数字混在一起。

### 0.1 状态卡片

| 维度 | 当前事实 | 主要风险 |
| --- | --- | --- |
| 功能覆盖 | 1Panel 34 个模块，DPanel 只覆盖概览与容器 | 功能越广，原生轨道与文档的同步成本越高 |
| 代码规模 | `lib` 1,098 个文件、198,708 逻辑行；四套原生界面约 9.9 万行 | 单文件过大，模块结构不统一，阅读与评审成本高 |
| 当前基线 | 164 个文件已修改、3 个文件未跟踪；HEAD 停在 2026-11-30 | 没有可信基线，重构与验证无法分离 |
| 静态门禁 | 台账记录 505 项存量告警；CI analyze 退出码可能被管道覆盖 | 规则存在，阻止能力不足 |
| 测试门禁 | 约 3,192 个用例；live 测试默认可跳过，集成测试手动触发 | 绿色结果不代表真实面板行为已验证 |
| 结构问题 | Shell 双向依赖、超大 Provider、模型重复、信封解包半迁移 | 改一个业务概念要动多个位置 |
| 文档 | 一份 4,515 行台账在维护，30 份既有文档早于当前状态 | 新人与 Agent 会按旧事实工作 |
| 优先动作 | 先恢复干净基线，再让门禁能失败，最后收敛结构 | 跳过前两步会让治理无法验证 |
| 待你决策 | 原生轨道范围、容器与编排归属、模型生成方式、凭据存储 | 这些决定会改变治理批次的范围 |

## 1. 项目是什么

### 1.1 产品定位

KenPanel（包名 `onepanel_client`）是一个跨平台的 Linux 运维面板客户端。它没有自己的服务端，直接连接用户已有的 1Panel、DPanel 面板，把面板的 Web 能力搬到手机、桌面与浏览器。

它解决的核心问题是：用户有多台服务器、多个面板时，不必反复登录不同网页，可以在一个客户端里切换服务器、查看状态、执行常用运维操作。

当前版本 `0.6.2+1`，许可证 GPL-3.0，仓库为 `IsKenKenYa/1Panel-Client`。

### 1.2 平台范围

| 平台 | 当前形态 | 说明 |
| --- | --- | --- |
| Android | Flutter MDUI3 | 主要移动端，API 24+ |
| iOS、iPadOS | SwiftUI 原生 + Flutter 回退 | 原生轨道承载主界面，Dart 共享业务 |
| macOS | SwiftUI 原生 + Flutter 回退 | 同上，另有独立窗口与菜单 |
| Windows | WinUI3 原生宿主 + Flutter 引擎 | 宿主进程内嵌 Flutter 引擎，界面由 C# 构建 |
| Linux | Flutter MDUI3 | 桌面壳，能力相对少 |
| HarmonyOS | ArkUI 原生 + Flutter 混合宿主 | 原生页面通过通道复用 Dart 业务 |
| Web | Flutter Web + Cloudflare 静态分发 | 浏览器直连面板，凭据加密存 IndexedDB |

这里有一个容易误解的点：多端界面按平台分开建设。Apple、Windows、HarmonyOS 各有一套原生界面；Flutter 同时保留 MDUI3 轨道作为所有平台都可用的一致基线。共享的是 Dart 业务层。

### 1.3 功能范围

README 宣称 1Panel 适配 34 个模块、425+ 个端点，覆盖仪表盘、文件、容器、应用、网站、AI、数据库、设置、防火墙、备份、计划任务、运行时、SSH、进程、主机、命令、脚本库、日志、工具箱、OpenResty、监控、终端、虚拟机、告警等。

这个功能广度是项目最大的资产，也是复杂度的主要来源。34 个模块意味着 34 套页面、Provider、Service、路由与测试，还意味着原生轨道要跟上同样的功能面。

DPanel 当前只覆盖面板概览与容器工作区，能力范围明显小于 1Panel。

### 1.4 开发与发布方式

- 1124 次提交，时间跨度 2025-09-12 到 2026-11-30。
- 提交者主要是同一个人在不同机器上的多个 Git 身份，另有少量自动化提交。从提交记录看，项目主要由一人完成，并配合多个 Agent 会话开发。
- 默认直接在 `dev-v2` 单主干提交，不新建分支。
- Android 通过 tag 触发发布，按 ABI 分成三个 APK；发布正文由脚本从 `CHANGELOG.md` 生成。
- iOS、macOS、Windows 有各自的构建工作流；HarmonyOS 与 Web 目前没有 CI 构建门禁。

单人主导加 Agent 并行，是这个项目很多现象的重要背景：功能推进速度很快，规范文档很多，但“谁来持续检查规范有没有被执行”这件事没有稳定答案。架构治理要解决的正是这个问题。

## 2. 规模、状态与基线

### 2.1 代码规模

统计口径：非生成 Dart 文件，排除 `*.g.dart`、`*.freezed.dart` 与 `lib/l10n/generated`；逻辑行指非空且非注释行。本文及问题清单中的文件行数默认使用逻辑行；需要与编辑器行号对应时，会另注“原始行”。

| 指标 | 数值 |
| --- | --- |
| `lib/` Dart 文件 | 1,072 |
| `lib/` 逻辑行 | 193,909 |
| 功能模块 | 33 个，`lib/features` 下 647 个文件 |
| 数据模型 | 125 个文件，约 797 个类 |
| API 客户端 | 40 个文件，12,222 行 |
| Provider 文件 | 103 个，98 个继承 `ChangeNotifier` |
| Service 文件 | 57 个功能服务 |
| Repository | 36 个，4,020 行 |
| 路由常量 | 141 个 |
| 国际化键 | 中英各 4,377 个，键集合一致 |
| 生成 l10n | 53,973 行，已提交到仓库 |
| 测试 | 542 个文件，85,877 逻辑行，约 3,192 个用例 |

文件规模分布（非生成代码）：

| 行数区间 | 文件数 |
| --- | --- |
| 少于 100 | 408 |
| 100 到 300 | 482 |
| 300 到 500 | 126 |
| 500 到 800 | 54 |
| 800 到 1,500 | 26 |
| 超过 1,500 | 5 |

最大的几个文件：`lib/core/channel/native_channel_write_handlers.dart`（逻辑 3,958 行，原始 4,616 行，被架构守卫列入白名单）、`lib/config/app_route_entries.dart`（1,446 行）、`lib/api/v2/ai_v2.dart`（1,066 行）、`lib/data/models/toolbox_models.dart`（1,032 行）。

### 2.2 原生轨道规模

| 轨道 | 文件数 | 逻辑行 |
| --- | --- | --- |
| iOS SwiftUI | 94 | 23,478 |
| macOS SwiftUI | 82 | 18,816 |
| Windows WinUI3 | 85 | 28,725 |
| HarmonyOS ArkUI | 116 | 28,066 |
| Apple 共享 Swift Package | 37 | 6,685 |
| Android、Linux 原生层 | 4 | 约 173 |

四套原生界面加起来约 9.9 万行，接近 Dart 功能层（`lib/features`，约 12.5 万行）的八成。原生轨道是产品要求；由此带来的事实是，每增加一个功能，要同步维护几套界面，这必须成为排期与验收时明确考虑的事项。

### 2.3 测试与文档

测试：542 个文件，按目录分布为 `test/features` 228 个、`test/api_client` 93 个、`test/core` 81 个、`test/widget_test` 24 个、`test/integration` 17 个、`test/bugfix` 20 个，其余为零散目录。约 2,701 个 `test` 与 489 个 `testWidgets`，105 处跳过标记，其中不少是“没有真实面板就跳过”的真机用例。

文档：审查前 `docs/development` 有 41 份顶层文档、38 个模块目录（175 份 Markdown、37,268 行），连同本次新建的 4 份，共 45 份顶层文档。另有 `AGENTS.md` 531 行、`CLAUDE.md` 198 行、中英 README 共 1,369 行、`CHANGELOG.md` 750 行。审查前的 41 份顶层文档中，有 30 份最近修改早于 2026-11，只有 11 份属于当前状态。

### 2.4 仓库重量

| 项目 | 体积或数量 |
| --- | --- |
| Git 跟踪文件 | 10,583 个 |
| `.git` 目录 | 282 MB |
| `.agents` 目录 | 6,919 个文件，156 MB |
| `docs/OpenSource/1Panel` 子模块 | 30 MB，v2.5.1 |
| `docs/` 全部 | 34 MB |
| `design/` 设计稿 | 73 个文件 |
| 根目录 `flutter_*.log` | 55 个，已被 `.gitignore` 忽略 |

`.agents` 是技能分发目录，包含大量上游技能文档。它被完整提交进仓库，使克隆、检索与 Agent 读取上下文的成本都明显上升。是否必须如此，值得单独决策。

### 2.5 工作区状态

这是当前最重要的状态事实（数字为审查开始时的状态；随后新增的四份文档也使工作区多了 4 个未跟踪文件）：

- `git status` 显示 164 个已修改文件、3 个未跟踪文件。
- 合计新增 13,357 行、删除 9,780 行。
- 改动覆盖 15 个 API 客户端、20 个数据模型、多个功能页面、Shell 抽屉、应用商店、测试与 golden 图。
- 最近提交停在 2026-11-30，工作区改动没有对应提交。
- 台账里有 4 个 `in_progress` 批次，其中多个写着“待提交后更新为 verified”。

这意味着当前工作区叠着多条任务线的改动：API 信封解包迁移、模型空值容错、M3E 分区组件迁移、应用商店界面、Shell 抽屉、应用锁、应用内更新。任何“先重构再验证”的计划，都必须先处理这个基线问题，否则无法判断失败来自重构还是在途改动。

### 2.6 本次审查没有验证的部分

只读审查不等于运行验证。以下内容没有在当前工作区实际执行：

- `flutter analyze`
- `flutter test`、`dart run test/scripts/test_runner.dart`
- `flutter build`、`xcodebuild`、`dotnet build`、`hflutter build hap`
- `flutter gen-l10n` 与 `build_runner`

尝试运行架构守卫脚本时，Flutter SDK 需要写入自身缓存目录，被当前文件沙箱拒绝。因此本报告引用两类证据：一是代码与配置的静态事实；二是台账中已经记录过的历史验证结果。凡引用台账结果，我都会标明“台账记录”，不把它当成当前工作区的已验证事实。

## 3. 架构与运行方式

本节只给摘要，完整图示在[架构地图](architecture_map.md)。

### 3.1 六层与真实调用链

一次典型操作按下面路径穿过：

`页面 -> Provider -> 模块 Service -> Repository -> api/v2 客户端 -> DioClient -> 面板`

- 页面不直接调用 API。全仓只有 5 个功能层文件 import `api/v2`，都属于允许的 `_service` 或 `_repository` 命名范围。
- Provider 不直接创建 Dio，也不直接 import API 客户端。
- Repository 当前的角色更像“当前连接的 API 客户端持有者”，少数带缓存与解析；Service 承担了大部分业务编排。
- DioClient 统一签名、业务码校验、重试、日志脱敏与异常转换。

### 3.2 状态所有权

- 应用级：设置、主题、应用锁、当前服务器、固定模块、传输管理器，在 `main.dart` 注入。
- 连接级：监控、仪表盘、网站、应用等 Provider 以“当前服务器 id 与 revision”为键重建。
- 模块级：各模块 Provider 由页面或模块外壳创建。
- 页面级：`StatefulWidget` 与 `setState`，全仓 606 处。

问题出在模块级：同一页面的 Provider 可能在路由表、模块注册表、页面内部各创建一次，作用域不同，状态无法共享。

### 3.3 多面板

1Panel 通过 HMAC-SHA256 签名访问 V2 接口；DPanel 通过账号登录获得 `accessToken`，走 Bearer 头。两者由 `PanelAdapter` 与 `PanelSession` 两个接口隔开，`PanelRegistry` 管理会话缓存。

边界上的两个问题：路由层直接认识 `DPanelAdapter` 这个具体实现；DPanel 页面在 Widget 内直接调用 `PanelSession`，绕过了 Provider、Service、Repository。

### 3.4 多端界面

这是本项目最需要被准确理解的复杂度：同一个功能最多存在四套原生界面，另有一套 Flutter 基线。

| 界面轨道 | 技术 | 共享内容 |
| --- | --- | --- |
| Flutter MDUI3 | Dart Widget | 全部 Dart 业务与状态 |
| Flutter 液态玻璃 | 同一套 Dart 页面，切换铬件 | 同上 |
| Apple 原生 | SwiftUI，iOS 与 macOS 共享部分组件 | 通过 MethodChannel 读 Dart 业务 |
| Windows 原生 | WinUI3，C# | 同上 |
| HarmonyOS 原生 | ArkUI，ArkTS | 同上 |

原生层不直接访问面板 HTTP，这一点执行得较好。代价是原生轨道每加一个功能，就要在 Dart 通道层增加读写方法，在原生侧增加页面与状态，再补原生测试。桥接层因此膨胀到 51 个文件、15,996 行，写通道单文件原始 4,616 行。

### 3.5 模块与路由

模块元数据分散在至少七个登记点：9 个壳内模块的标识在 `ClientModule` 枚举，页面构造在 `ModuleRegistry`，面板入口在面板分区，路由在路由常量与路由条目，壳内映射在 `shell_navigation`，四套原生入口还各有一份。路由本身已经收敛到 `RouteRegistry`，这是一次有效的重构；但“新增模块要改哪些地方”仍然没有单一清单。

### 3.6 构建与发布

Android 通过 tag 触发，按 ABI 产出三个 APK，并校验 CHANGELOG 版本条目。iOS、macOS、Windows 有平台构建工作流，但只监听各自平台目录的变更。HarmonyOS 与 Web 没有 CI 构建门禁，Android 只在 tag 时构建。CI 使用的 Flutter 版本写的是 `3.x`，与项目要求的 `3.44.9` 不一致，构建结果不可复现。

## 4. 工程健康度

评分只用于判断方向，精确程度有限。5 分表示“规则清楚、执行稳定、可放心并行开发”，1 分表示“依赖个人记忆、改一处可能坏多处”。

| 维度 | 分数 | 判断 |
| --- | --- | --- |
| 分层与依赖方向 | 3.5 / 5 | UI 不直连 API 这条规则守住了；core 反向依赖 features、shell 双向耦合仍在 |
| 单一事实来源 | 2 / 5 | 信封、路由、主题、日志有单一入口；模型、模块元数据、文档状态源仍是多份 |
| 消除平行实现 | 2 / 5 | 原生轨道属于产品要求；但桌面壳、未引用页面、重复 API 客户端属于可删除的平行实现 |
| 模块内聚 | 2.5 / 5 | 多数模块边界清楚；超大 Provider 同时承担多个业务域，安全与监控模块尤其明显 |
| 变更局部性 | 2 / 5 | 新增模块要改七处以上；同一页面的 Provider 在多个入口各自创建 |
| 测试保护 | 2.5 / 5 | 用例数量多，模块覆盖全；但 live 测试默认可跳过，覆盖率无门禁，golden 只有 12 张图 |
| CI 与防回归 | 2 / 5 | 守卫脚本存在且规则具体，但没有接入 CI；analyze 退出码被管道覆盖；集成测试手动触发 |
| 文档 | 1.5 / 5 | 有一份 4,515 行的实时台账，但同时存在多份过期路线图与互相矛盾的数字 |
| 依赖与构建 | 2.5 / 5 | 依赖声明完整；Retrofit、Freezed 未使用，mockito 放错位置，7 条依赖覆盖，CI 版本未固定 |
| 安全 | 3 / 5 | 签名单一来源，Web 加密实现完整，日志脱敏认真；macOS 与 HarmonyOS 凭据是明文 JSON，允许忽略证书 |
| 可观测性 | 1.5 / 5 | 本地日志完善；没有崩溃上报，Web 日志只在内存，IPv6 未脱敏，大量异常被宽泛捕获 |
| Agent 可操作性 | 2.5 / 5 | 规则多、守卫多，但仓库体积大、文档噪声多、在途改动多，Agent 很难判断哪份文档是当前事实 |

整体判断：项目的结构骨架已经形成，分层、共享组件、设计令牌、路由注册表、信封解析都做过有意识的收敛；真正欠缺的是治理闭环。规范被写下来了，但没有稳定执行；重构做了一半，旧实现没有删干净；文档在更新，但旧文档没有退役。

## 5. 问题清单

优先级说明：P0 表示不先处理就无法建立可信基线；P1 表示结构性成本，会在每次功能迭代中持续放大；P2 表示明确的改进项，可以排入后续批次。

### P0

#### P0-1 工作区混有多条任务线的未提交改动

- 现象：164 个修改文件、3 个未跟踪文件，新增 13,357 行、删除 9,780 行；覆盖 API 解包迁移、应用商店 UI、Shell 抽屉、模型生成、测试 mock 等多个主题。
- 证据：`git status --porcelain`、`git diff --numstat`；改动最大的文件包括 `installed_app_detail_page.dart`（+574 行）、`mobile_more_modules_drawer.dart`（+555 行）、`app_models.g.dart`（重写 688 行）。
- 影响：无法建立可重复的行为基线；评审无法按主题进行；回退粒度失效；台账中 4 个 `in_progress` 批次无法收口。
- 方向：按任务线分成 4 到 6 个提交，每个提交只包含一个主题；不能按主题分开的部分先放入独立的临时分支或工作树。提交后再跑完整门禁，更新台账状态。后续每批治理开始前确认 `git status` 干净。

#### P0-2 静态分析与架构守卫没有形成真实门禁

- 现象：台账两次记录全仓 `flutter analyze` 有 505 项既有 warning/info；CI 的 analyze 步骤把输出通过管道交给 `tee`，没有启用 `pipefail`，退出码可能被覆盖；两个架构守卫脚本只在本地 `test_runner.dart` 内调用，CI 直接运行 `flutter test`，不执行守卫。
- 证据：`docs/development/modules/阶段总计划.md:111`、`:125`、`:342`；`.github/workflows/flutter-ci.yml:56`；`test/scripts/test_runner.dart:310-315`；`test/scripts/check_flutter_ui_guards.dart`。
- 影响：1500 行上限、禁止直接弹 SnackBar、禁止 UI 导入 API、禁止裸 `Dio()` 等规则在 CI 中不生效；静态问题可以从 PR 进入主干。
- 方向：CI 中把 analyze 改成分步判定，启用 `bash -o pipefail` 或检查输出；把两个守卫脚本加入 CI；为 505 项存量问题建立“基线数量只降不升”的棘轮，先阻止新增，再分批清零。
- 修复状态（2026-12-03，I-02、I-09、I-10、I-21、I-22、I-23、I-31）：新增 `test/scripts/check_analyze_baseline.dart` 与 `test/scripts/analyze_baseline.txt`，用“error、warning、info 均不得超过基线”的方式接管 analyze；CI 的 analyze 步骤改为执行该脚本，并新增架构守卫步骤与“基线不允许上调”的对比步骤。I-09 清理 32 项 warning，I-10 清理 473 项 info；基线现在为 0/0/0，`flutter analyze --no-pub` 直接退出 0。I-21、I-22、I-23 分别在 `lib/core`、`lib/shared`、`test/api_client` 启用 `strict-casts` 并清零 24 处类型转换错误；I-31 把 `strict-casts` 扩展到 `lib/data/repositories`、`lib/data/panels` 与 `test/scripts`。本地验证通过，GitHub Actions 实跑待确认。

#### P0-3 测试门禁给出的“通过”不可信

- 现象：未设置 `RUN_LIVE_API_TESTS` 时，集成测试直接返回成功；大量用例在缺少 API Key 时打印提示后直接 `return`；集成测试工作流只在手动触发；UI 测试 CI 只运行 `test/ui` 的 6 个文件；没有覆盖率门禁；覆盖率文件停在 2026-02-15。
- 证据：`test/scripts/test_runner.dart:397-407`；`test/api_client/setting_update_verify_test.dart:26-30`（缺密钥直接返回）；`.github/workflows/flutter-integration.yml:3-4`（只有 `workflow_dispatch`）；`.github/workflows/flutter-ui-test.yml:48`；`coverage/lcov.info` 日期为 2026-02-15。
- 影响：单元测试数量很多，但真实面板行为、跨层集成、UI 视觉回归都可能在 CI 中完全不被检查；运行门禁的人看到的仍然是绿色。
- 方向：把测试分成三条明确的门禁：纯单元与组件测试必跑；需要真实面板的测试显式 `skip` 并单独设置凭据任务；覆盖率生成报告并设最低阈值。测试集中缺密钥的 `return` 全部改为 `skip:`，让报告能区分“没跑”和“通过”。
- 修复状态（2026-12-03，I-03）：`test_runner.dart` 的 `integration` 命令在未设置 `RUN_LIVE_API_TESTS` 时直接失败，`all` 命令在集成跳过时输出“集成测试已跳过”，不再只写“全量测试通过”；CI UI 任务改为执行本地可运行的 widget 套件，并保留 `test/ui` 全目录。`test/api_client` 中 212 处缺密钥早退尚未迁移（T-A04b）。
- 修复状态（2026-12-03，I-04）：新增 `test/test_env_config.dart`，runner 与测试共用“进程环境变量 > `.env`”的读取顺序；`RUN_LIVE_API_TESTS` 与旧开关 `RUN_INTEGRATION_TESTS` 任一为真即启用 live 测试；启用 live 但缺少 `PANEL_BASE_URL` 或 `PANEL_API_KEY` 时直接失败。测试跳过数量统计尚未完成（T-A04e）。
- 修复状态（2026-12-03，I-06）：`flutter-integration.yml` 改为执行 `test_runner integration`，新增凭据检查步骤，缺少 secrets 时直接失败；测试不再能在没有凭据的手动工作流里静默给出绿色结果。
- 修复状态（2026-12-03，I-08）：`test_runner` 在 unit、ui、integration 结束时输出“通过 / 跳过 / 失败套件”统计；`unit` 为 1372/4/0，`ui` 为 651/0/0。缺密钥早退仍有 200 处（T-A04b）。
- 修复状态（2026-12-03，I-14）：新增 `TestEnvConfig.skipLiveTests` 与 `skipDestructiveTests`；5 个 `test/api_client` 文件（12 个用例）改为声明层 `skip:`，缺密钥时报告显示跳过。
- 修复状态（2026-12-03，I-15）：第二批 10 个 `test/api_client` 文件（30 个用例）完成声明层 `skip:` 迁移；累计 15 个文件、42 处。
- 修复状态（2026-12-03，I-16）：第三批 10 个文件（54 个用例）完成迁移；累计 25 个文件、96 处。
- 修复状态（2026-12-03，I-17）：最后 9 个文件完成迁移；`test/api_client` 的 34 个文件全部收口，`!hasApiKey` 早退为 0。关闭开关时 9 个文件通过 4 项、跳过 139 项，未发出网络请求。T-A04b 完成。

### P1

#### P1-1 Shell 成为双向依赖枢纽

- 现象：20 多个功能模块 import `features/shell`，而 `module_registry.dart` 又 import 这些模块的页面与 Provider；`server_aware_page_scaffold.dart` 被 57 个文件引用，`current_server_controller.dart` 41 个，`shell_navigation.dart` 23 个。
- 证据：跨功能 import 统计；`lib/features/shell/module_registry.dart`；`lib/features/shell/widgets/server_aware_page_scaffold.dart`。
- 影响：模块无法独立阅读与测试；新增模块会复制对 shell 的依赖；一次共享页面骨架改动会影响 57 个页面。
- 方向：把服务器上下文、页面骨架、列表底部留白、路由跳转工具上移到 `lib/core` 或 `lib/shared`；shell 只保留“组合与导航”职责，保持单向依赖。
- 修复状态（2026-12-03，I-07、I-45、I-46）：已加入架构边界守卫，`feature_to_shell` 与 `core_to_features` 存量被冻结，只允许下降；实际迁移尚未开始，因为 167 个在途修改文件里包含大量相关 import 文件，改动会混入他人的未提交修改。I-45 先把被 4 个功能模块与 2 个核心通道共用的 `GroupService` 从 `features/group/services` 迁到 `lib/core/services`，`core_to_features` 由 148 降到 146。I-46 新增 `test/scripts/check_cross_feature_imports.dart` 与 `docs/development/cross_feature_dependencies.md`，把 41 条功能模块之间的横向依赖逐条判定为双向、需上移、合理或待决策，并冻结存量，新增依赖直接失败。

#### P1-2 同一职责存在多套表现层实现

- 现象：`PlatformAdaptiveShellPage` 原始 726 行，全仓没有任何地方实例化；macOS 与 Windows 的 shell 内容页高度同构，两个文件分别只有 184 与 220 原始行，diff 达到 210 行；平板在 `AppShellPage` 内有两条渲染分支；桌面与移动壳共四套：`desktop_shell_page`、`macos_shell_content_page`、`windows_shell_content_page` 与 `app_shell_page`。
- 证据：`lib/features/shell/platform/platform_adaptive_shell_page.dart:26`；`lib/ui/desktop/macos/app/macos_shell_content_page.dart`；`lib/ui/desktop/windows/app/windows_shell_content_page.dart`；`lib/features/shell/app_shell_page.dart:106-115`。
- 影响：同一交互要改多处；无引用实现会误导后续开发者；平板行为与桌面行为容易分叉。
- 方向：先删除无引用实现；再把 macOS 与 Windows 的内容页抽成公共基类，只保留平台差异；平板分支合并成一套导航决策。
- 修复状态（2026-12-03，I-02、I-42、I-57）：I-02 已删除无引用的 `PlatformAdaptiveShellPage`。I-42 处理表现层辅助函数的多套实现：删除 `server_bento_metrics.dart` 对 `formatBytes`/`formatCompactUptime` 的转发 export，删除只剩转发的 `formatCompactBytes` 别名；把被 dashboard、containers、server 三个模块共用的 `metricHealthColor` 与 `accessibleMetricTextColor` 从服务器模块的 widget 文件迁到 `lib/core/theme/metric_colors.dart`；消费方改为直接 import core。I-57 删除遗留的 `lib/features/auth`（`AuthProvider`、`AuthService`、`AuthRepository`、`AuthSessionStore`、`LoginPage` 共 5 个文件、1,150 行）：整套实现只被它自己的两个测试引用，真实登录界面由面板适配层与 `security` 模块承载。壳内容页合并与平板分支合并仍未开始。

#### P1-3 页面与 Provider 的作用域不一致

- 现象：`WebsiteTemplateProvider` 在路由表里创建 4 次；`GroupCenterProvider` 在路由表与页面内部各创建一次；`SystemLogsProvider` 在路由表创建两次；`WebsitesPage` 在路由表与模块注册表各构造一次。
- 证据：`lib/config/app_route_entries.dart:444-482`、`:667`、`:955-965`；`lib/features/shell/module_registry.dart:182`、`:202`。
- 影响：从不同入口进入同一页面时状态不共享，可能出现重复请求、筛选条件丢失、返回后状态不同。
- 方向：页面构造统一走 `ModuleRegistry`；Provider 生命周期按模块统一决定，路由表只负责参数传递，不再自行创建模块级 Provider。

#### P1-4 状态层承担过多职责

- 现象：`ContainersProvider` 逻辑行 786，覆盖容器、镜像、仓库、模板、daemon 配置五个业务域，近 40 个状态字段、41 次 `notifyListeners`；`MonitoringProvider` 逻辑行 673，同时持有 Service、本地数据源、定时器、可见页面集合与缓存；`PanelAccountSecurityProvider` 逻辑行 873，28 个字段，混合登录、验证码、MFA、Passkey、会话刷新。
- 证据：`lib/features/containers/containers_provider.dart:154-887`；`lib/features/monitoring/monitoring_provider.dart:110-165`；`lib/features/security/panel_account_security_provider.dart:35-80`。
- 影响：无法为单个业务域写独立测试；并发状态组合爆炸；任何字段改动都可能影响无关功能。
- 方向：按业务域分成多个状态对象；持久化下沉到数据源，定时调度独立成控制器；逐步用密封状态类型替代 `isLoading` 与 `error` 的组合。

#### P1-5 Repository 职责不统一，且可以被绕过

- 现象：36 个仓库中 7 个完全不调用 API；机械统计 364 个方法中 53 个是单行转发；10 个 Service 直接通过 `ApiClientManager` 取客户端，绕过仓库；DPanel 的 Widget 直接调用 `PanelSession`。
- 证据：`lib/data/repositories/app_repository.dart:14-21`、`container_repository.dart:15-26`；`lib/features/server/panels/dpanel_module_sections.dart:86-116`。容器模块的两处绕过已在 I-72 收口，其余绕过点见修复状态。
- 影响：“Repository 是数据单一来源”这条规则名不副实；缓存、解析、错误策略没有统一入口；测试无法只替换数据层。
- 方向：明确一层职责：Repository 负责取数与数据加工、缓存、错误映射；Service 负责业务编排。禁止 Service 与 Widget 直接获取客户端或会话；对只做转发的仓库，要么合并进 Service，要么补齐真实的数据层能力。
- 修复状态（2026-12-03，I-72、I-73）：容器模块的两处绕过已收口，`ContainerService` 改为调用 `ContainerRepository.listComposeProjectsPage()` 与 `streamContainerLogs()`。网站模块的两处也已收口：`WebsiteAccountService` 与 `WebsiteTemplateService` 不再各自缓存 `WebsiteV2Api`，改为注入 `WebsiteRepository` 并调用公开的 `ensureWebsiteApi()`。`lib/features` 里剩余的 `ApiClientManager.instance.get*` 从 10 处降到 3 处，剩下的三处分别是设置页的诊断工具（按用户填写的配置取客户端）、防火墙服务与文件传输服务（按目标服务器配置取客户端）。

#### P1-6 模型层单一来源破裂

- 现象：同一业务概念存在多份类定义：`PageResult` 在 `common_models` 与 `app_models` 各一份；`SystemInfo` 在 `common_models` 与 `setting_models` 各一份；`GroupCreate`、`GroupUpdate`、`GroupSearch`、`CommonBackup`、`RecordSearch` 各有两份；`SettingUpdate` 同时出现在模型层与 `setting_v2.dart`；`Snapshot*` 在 `setting_v2` 与 `snapshot_v2` 重复；`ContainerStats` 同时出现在模型与 Provider。
- 证据：跨文件重名类统计；`lib/data/models/common_models.dart:88`、`:540`；`lib/data/models/app_models.dart:936`；`lib/data/models/setting_models.dart:68`、`:176`；`lib/api/v2/setting_v2.dart:884`；`lib/features/containers/containers_provider.dart:10`。
- 影响：字段漂移；同一响应在不同入口解析成不同对象；修一个兼容问题要改多处。
- 方向：每个业务概念只保留一份模型；API 客户端不再定义模型；先选一个模块（建议设置或容器）完成迁移，再复制到其他模块。
- 修复状态（2026-12-03，I-47、I-48、I-49）：I-47 新增 `test/scripts/check_duplicate_types.dart` 与基线文件，冻结同名公开类型，新增同名类型直接失败；条件导入的 5 个 stub/web 类型与文件私有类型登记为允许；新增 `docs/development/duplicate_type_inventory.md`，逐条给出字段差异、外部调用方数量与判定。I-48 删除了 4 组确认无调用方的同名定义：`ContainerComposeLogSearch`（两处）、`FileType`（数据层枚举删除，页面里的 `typedef` 别名改用 `PreviewFileType`）、`SSLCertificateInfo`（两处）、`SecurityConfig`（两处），共删除 479 行。I-49 删除了 `logs_models.dart` 的 `LogLevel`（日志查看器那份仍在使用）与 `website_models.dart` 的 `SSLApply`，同名类型从 17 个名字 34 处定义降到 11 个名字 22 处定义。其余合并与改名等在途的 `common_models.dart`、`app_models.dart`、`monitor_v2.dart`、`ssl_detail_models.dart`、`containers_tab.dart` 提交后再做。

#### P1-7 响应信封解包迁移只做了一半

- 现象：已经有 `ApiEnvelope` 与 `ApiResponseParser` 两个集中入口，但仍有约 170 处私有 `_unwrap` / `_extract`，48 处 `fallbackToRootMap`，96 处直接 `as Map<String, dynamic>`；至少 10 个客户端完全自建解包，另有 8 个混用两种写法；`ai_v2.dart`、`panel_session_client.dart`、`dpanel_adapter.dart` 各有一套独立逻辑。
- 证据：`lib/core/network/api_envelope.dart`；`lib/api/v2/api_response_parser.dart`；`lib/api/v2/ai_v2.dart:15`；`lib/api/v2/compose_v2.dart`；`lib/core/network/panel_session_client.dart:515`；`lib/data/panels/dpanel_adapter.dart:629`。
- 影响：成功码、空数据、根映射回退的语义在各处不同；新端点只能靠复制既有写法，缺陷会继续扩散。
- 方向：完成当前工作区已经开始的迁移，删除所有私有解包；解析失败显式抛出；用接口约定测试固定“信封、空数据、根映射、HTML 回退”四种场景。
- 修复状态（2026-12-03，I-53、I-54）：新增 `test/scripts/check_envelope_unwrapping.dart` 与基线，只统计 `response.data?['data']` 与 `response.data as Map/List` 两种手工写法（列表元素断言不计入）。两轮合计迁移 54 处，总量从 88 处降到 40 处；`runtime_v2`、`logs_v2`、`compose_v2`、`task_log_v2`、`process_v2`、`script_library_v2`、`container_v2`、`firewall_v2`、`disk_management_v2`、`host_tool_v2`、`system_group_v2` 已清零，`firewall_v2` 的 `_extractMapPayload` 与纯转发的 `_unwrapMap` 两个私有方法已删除。剩余 40 处集中在 `backup_account_v2`、`command_v2`、`cronjob_v2`、`ssh_v2`、`file_v2`、`ssl_v2`、`monitor_v2`、`docker_v2` 等有在途改动的文件与 `task_log_v2` 的 1 处标量取值。清单见 `docs/development/envelope_unwrapping_inventory.md`。

#### P1-8 超时与重试策略分裂

- 现象：三套默认超时并存：`api_constants` 为 8/8/8 秒，`panel_http_client` 为 10/15/10 秒，GitHub 客户端为 15/30 秒；另有十余处端点级覆盖，例如应用安装参数 5 分钟、SSH 信息 40 秒。重试拦截器只对没有请求体的 GET/HEAD 生效，只重试一次，间隔固定 1 秒；代码中 836 处 POST 调用、176 处 GET 调用，重试几乎不覆盖写操作。
- 证据：`lib/core/config/api_constants.dart:14-19`；`lib/core/network/panel_http_client.dart:11-13`；`lib/api/github/github_release_api.dart:13-14`；`lib/core/network/interceptors/retry_interceptor.dart:35-57`；`lib/api/v2` 中 POST 与 GET 调用计数。
- 影响：偶发超时没有补偿；不同面板与不同端点的失败表现不可预期；重试配置看起来存在，实际覆盖很低。
- 方向：建立单一超时表，按接口类别给出默认值与例外；重试策略按“是否幂等”定义，写操作只对明确的幂等端点重试；记录每次例外的原因。
- 修复状态（2026-12-03，I-33、I-34）：新增 `lib/core/network/api_timeout_policy.dart` 与 `docs/development/api_timeout_policy.md`，按等待原因给出命名常量；默认超时改为 `Duration` 常量并删除 `ApiConstants` 的三个整数常量，15 处调用改为引用策略常量，数值不变。重试拦截器核对后确认已按幂等性限定（无请求体的 GET/HEAD、非流式、单次重试、尊重 Retry-After）。`app_v2`、`setting_v2`、`update_v2`、`ssh_v2` 的 6 处覆盖仍在字面量状态，等当前在途修改提交后迁移。

#### P1-9 平台能力 facade 存在空承诺

- 现象：`PlatformMediaService.preview` 目前恒定返回 `false`；`PlatformDownloadService` 只有 HarmonyOS 实现；Flutter MDUI3 轨道在 iOS、macOS、Windows、Linux 上调用文件下载会抛出 `UnsupportedError`，而原生 iOS 轨道支持下载。
- 证据：`lib/core/platform/services/platform_media_service.dart:22-27`；`lib/features/files/providers/files_provider_system_part.dart:112-121`；`ios/Runner/UI/Modules/Files/FilesView.swift:464`。
- 影响：被称为“全平台基线”的 MDUI3 在多个平台缺基础能力；用户被迫切到原生轨道；接口存在但不可用，调用方无法提前判断。
- 方向：要么补齐非 HarmonyOS 实现，要么删除未使用接口；能力判断统一由 `PlatformCapabilities` 回答，界面据此隐藏或提示，不再靠捕获异常。
- 修复状态（2026-12-03，I-56、I-61）：`PlatformMediaService` 在整个仓库（`lib/`、`test/`、四个原生轨道）里没有任何引用，唯一方法恒返回 `false`，已连同 `PlatformMediaPreviewRequest`、`PlatformMediaKind` 一并删除；`AGENTS.md`、`.kiro/steering/development_workflow.md`、`cross_platform_ui_governance.md`、`harmonyos_build_and_sideload.md` 的 facade 清单同步去掉它。I-61 删除了 `PlatformDownloadService` 抽象接口与 `UnsupportedPlatformDownloadService`：只有一个真实实现（`OhosDownloadService`），调用方 `TransferManagerProvider` 直接注入具体类型，接口没有承担「支持或不支持」的判断；任务数据定义改为 `lib/core/platform/services/platform_download_task.dart`，facade 清单里的下载能力名称换成 `OhosDownloadService`。MDUI3 在 iOS、macOS、Windows、Linux 的下载能力仍缺失，`isDownloadSupported` 仍由 `PlatformCapabilities` 回答。I-64 新增 `docs/development/platform_capability_matrix.md`，把 9 个能力开关的判定条件、生产调用方与界面行为逐条写明；删除 `supportsSecureStorage`、`supportsNativeLogExport`、`supportsNativeMediaPreview`、`supportsPasskeys` 四个零调用方开关；`lib/main.dart` 里手写的桌面判定改为调用能力对象；新增 `check_platform_capability_consumers.dart` 要求每个开关都有调用方且登记在对照表里。

#### P1-10 模块元数据分散，新增模块的变更范围过大

- 现象：34 个功能模块里只有 9 个是壳内模块（`servers`、`files`、`containers`、`apps`、`websites`、`ai`、`vm`、`settings`、`verification`），其余通过路由进入。壳内模块的标识、页面构造、面板入口、路由、壳内映射与四套原生入口分散在七个位置。
- 证据：`ClientModule` 枚举、`ModuleRegistry`、`one_panel_module_sections` 与 `dpanel_module_sections`、`app_route_constants` 与 `app_route_entries`、`shell_navigation`，以及四套原生入口；`docs/development/modules/阶段总计划.md` 记录过“`kPinnableClientModules` 漏加 `ClientModule.vm`，虚拟机界面不可达”。
- 影响：新增模块容易漏改；模块能力、图标、颜色、可固定性、面板支持无法从一处读取；原生轨道与 Dart 模块清单容易不同步。
- 方向：建立一份模块清单，描述标识、标签、图标、颜色、路由、面板能力、是否可固定、原生入口名；Dart 侧从清单生成或校验，原生侧只消费稳定标识。

#### P1-11 文档状态源分裂，历史文档没有退役

- 现象：`阶段总计划.md` 4,515 行，由多份文档拼接而成，“文档定位”“规范源”“阶段目标”“当前问题基线”各出现两次；同时存在 `archive/project_roadmap.md`、`archive/module_planning_index.md`、`api_coverage.md`、`archive/todo_wip.md` 四份各自声明状态的文档；README、CLAUDE、模块索引中的数字与代码不一致。
- 证据：`docs/development/modules/阶段总计划.md:3` 与 `:1786`；`docs/development/archive/project_roadmap.md:5-8`（版本 0.5.0-alpha）；`docs/development/archive/module_planning_index.md:12`（版本 0.5.0-alpha，114 个模型）；`docs/development/api_coverage.md:8-9`（26 个客户端、31 个模型）；`README.md:255`（77 个模型）、`:198`（39 个客户端）；`CLAUDE.md:13-14`（77 个模型、39 个客户端）；`docs/CODE_WIKI.md` 写 MD5 签名，实际为 HMAC-SHA256。
- 影响：新人与 Agent 会按过期数字判断覆盖率；同一“完成状态”有多个互相矛盾的来源；真正的当前事实只存在于一份 4,515 行的台账里。
- 方向：把文档分成三类：现行事实、历史证据、自动生成。现行事实只保留 `AGENTS.md`、架构地图、阶段总计划与少量操作指南；历史文档统一移入归档目录并在顶部标注“仅历史参考”；数字类事实改为由脚本生成或由 CI 校验。
- 修复状态（2026-12-03，I-12、I-18、I-24、I-25、I-26、I-27、I-28、I-29、I-30）：README、README.zh 与 CLAUDE 的模型数从 77 改为 135，模块数从 33 改为 34，端点描述改为 870+ 个不同路径、1,029 处调用；Retrofit 描述改为 Dio。I-18、I-24、I-25、I-26、I-28、I-29 已把 36 份历史文档移入 `docs/development/archive/` 并加历史标注。I-27 把 TESTING 文档更新为当前门禁说明，并修正 CODE_WIKI 的 MD5 描述。I-30 增加 `check_doc_metrics.dart`，把关键数字接入 CI 与 unit 门禁。T-A07 完成；清单与索引自动生成仍待 T-C11。

#### P1-12 依赖与构建配置失序

- 现象：`retrofit`、`retrofit_generator`、`freezed` 声明了但代码中完全没有使用；`mockito` 被放在生产依赖，应当归入测试依赖；`pubspec_overrides.yaml` 有 7 条覆盖，其中把 `flutter_lints: 5.0.0` 覆盖到 `^6.0.0`；有 1 个 Git 依赖；CI 使用 `flutter-version: "3.x"`，与项目要求的 3.44.9 不一致。
- 证据：`pubspec.yaml:43-45`、`:103`、`:143`；`pubspec_overrides.yaml`；`.github/workflows/flutter-ci.yml`、`flutter-ui-test.yml`、`flutter-integration.yml` 中的 Flutter 版本。
- 影响：构建结果不可复现；依赖解析被覆盖规则影响；新人会以为项目使用 Retrofit，实际全部是手写客户端。
- 方向：删除未使用依赖；测试库归位；把覆盖项集中记录原因与退出条件；CI 固定 Flutter 版本并定期升级。
- 修复状态（2026-12-03，I-01）：已删除 `retrofit`、`retrofit_generator`、`freezed`、`freezed_annotation`，`mockito` 已移到 `dev_dependencies`；`pub get` 移除了 11 个不再被依赖的包。CI 的 Flutter 版本已在 I-02 固定为 3.44.9；依赖覆盖退出条件尚未处理。

#### P1-13 原生桥接层超大且反向依赖业务

- 现象：`lib/core/channel` 有 51 个文件、15,996 行；`native_channel_write_handlers.dart` 原始 4,616 行（逻辑 3,958 行）、约 177 个处理函数；`lib/core` 有 146 处相对 import 指向 `lib/features`，分布在 34 个文件。
- 证据：文件行数；`grep` 反向 import 统计；`lib/core/channel/native_channel_write_handlers.dart:8-48`。
- 影响：核心层与业务层互相缠绕；原生能力改动牵动大量业务代码；单文件过大使评审与回归成本上升。
- 方向：桥接层只调用 facade 或 Repository 接口，业务编排放到 Service；按业务域把写通道分成多个文件；保留现有通道名与返回结构，避免原生侧同步改动。
- 修复状态（2026-12-03，I-07）：已加入架构边界守卫，`core_to_features` 存量 148 条被冻结；写通道分文件与反向依赖迁移尚未开始。

#### P1-14 凭据存储与传输安全的取舍需要明确

- 现象：macOS 与 HarmonyOS 的面板凭据保存在应用目录下的明文 JSON（权限 0600），没有走系统密钥库；连接配置允许“忽略证书校验”；Web 与移动端允许 HTTP 面板地址，只在界面上做风险确认；`.env.example` 仍写 MD5 签名公式，与实现的 HMAC-SHA256 不一致。
- 证据：`lib/core/storage/platform_secure_storage.dart:46-51`；`lib/core/storage/local_credential_vault.dart:91`；`lib/core/network/dio_client.dart:68-86`；`web/_headers`；`.env.example:12`；`lib/core/network/onepanel_auth_headers.dart:23`。
- 影响：面板 API Key 等同于面板控制权；明文文件进入备份或被同用户进程读取即泄露；新接入者照示例实现会全部 401。
- 方向：macOS 回到 Keychain 或对文件内容做加密；HarmonyOS 接系统加密存储；把“允许忽略证书”和“允许 HTTP”标成显式高危选项并记录确认；修正 `.env.example` 并加入文档检查。

#### P1-15 可观测性与错误处理不足

- 现象：没有崩溃收集服务；全仓 1,055 个 `catch`，其中 653 个是不指定异常类型的宽泛捕获，10 个空捕获；Provider 普遍把错误转成字符串；Web 日志只保留内存 2,000 行，刷新即丢；日志只掩码 IPv4，不处理 IPv6；`native_channel_write_handlers.dart` 中约 176 处日志调用没有包名。
- 证据：静态模式统计；`lib/core/services/logger/log_file_manager_service.dart:33-37`；`logger_service.dart:44-59`；`lib/core/channel/native_channel_write_handlers.dart` 中的裸日志调用。
- 影响：线上问题只能靠用户描述；错误被吞后界面显示空数据；日志无法按模块过滤。
- 方向：接入可脱敏的崩溃上报；统一捕获与错误分类规则，禁止空捕获；日志包名与 IPv6、URL 脱敏纳入守卫；Web 日志持久化到 IndexedDB。
- 修复状态（2026-12-03，I-36、I-37、I-38、I-39、I-40）：新增 `test/scripts/check_empty_catches.dart` 与基线文件，禁止新增空捕获并接入 CI 与 `unit` 门禁；4 个干净文件里的 7 处空捕获已补上带包名的日志与容忍原因，存量从 10 降到 3（剩余 3 处在 `app_icon.dart`，该文件正在被另一批改动编辑）。I-37 把脱敏提取为 `lib/core/services/logger/log_sanitizer.dart`，公网 IPv6 与 IPv4 一并掩码；I-38 让同一模块遮蔽 URL 的账号密码与查询参数值，主机与路径保留。I-39 新增 `test/scripts/check_log_packages.dart` 并接入门禁，13 个文件共 275 处裸日志调用改为带包名形式，存量归零。I-40 让 Web 日志经 `BrowserLogStore` 写入 IndexedDB，刷新页面后仍可读取，内存缓冲改用 `WebLogBuffer` 按行数与字符数双重上限裁剪。崩溃上报与宽泛捕获仍未处理。

#### P1-16 仓库体积与技能资产的管理方式

- 现象：Git 跟踪 10,583 个文件，`.git` 282 MB，`.agents` 6,919 个文件、156 MB；`docs/OpenSource/1Panel` 子模块 30 MB；根目录有 55 个本地日志、2 份分散的设计分析文档；`design/` 73 个设计稿文件也在版本控制中。
- 证据：`git ls-files` 统计；`du -sh` 结果；根目录文件列表。
- 影响：克隆慢；搜索与 Agent 读取上下文时噪声大；技能文档的版本与项目代码版本绑在一起，升级技能会产生大量无意义 diff。
- 方向：技能资产改为按需安装或独立分发；OpenSource 继续保留子模块；根目录日志清理并确认忽略规则；设计稿与历史分析文档移入 `docs/design/` 或归档目录。
- 修复状态（2026-12-03，I-20）：删除根目录 55 个本地日志与 `analyze-output.txt`；两份根目录模块分析文档移入 `docs/development/archive/`。技能资产与 `design/` 的体积问题尚未处理。

#### P1-17 测试数量与保护能力不匹配

- 现象：约 3,192 个用例，但 golden 只有 1 个测试文件、12 张图；17 个 `*.mocks.dart` 生成文件共 6,304 行被提交；93 个 API 客户端测试中有 21 个没有 `expect`；104 个测试文件直接 `new DioClient`，绕过生产客户端；UI 组件覆盖门禁以“测试源码提到组件名”为判定，281 个组件中 217 个未覆盖。
- 证据：`test/api_client/`；`test/widget_test/settings_logs_golden_test.dart`；`test/widget_test/goldens/`；`test/ui` 覆盖率门禁文件。
- 影响：测试数量增长快，但关键交互、视觉一致性、接口约定行为的保护弱；生成文件进入版本控制会放大评审体积。
- 方向：API 测试必须断言请求与响应；golden 覆盖关键页面与主题；mocks 改为构建时生成或不提交；覆盖率门禁按目录设阈值。
- 修复状态（2026-12-03，I-13）：新增 `flutter-coverage.yml`，对 unit 子集生成覆盖率报告并校验 9.0% 下限；当前实测 9.9%。全仓覆盖率暂时不能作为门禁，`test/features/databases/database_layout_policy_test.dart` 因在途修改处于失败状态，且完整测试集包含 10 个未门控的 live 用例。

#### P1-18 CI 平台门禁覆盖不足

- 现象：iOS、macOS、Windows 工作流只在各自平台目录变更时触发，纯 Dart 改动不会触发任何平台构建；Linux、HarmonyOS、Web、Android PR 没有构建任务；macOS 与 Windows 的 `paths` 没有包含自身 workflow 文件，修改 workflow 本身不会触发验证。
- 证据：`.github/workflows/ios-build.yml:7-13`；`macos-build.yml:7-13`；`windows-native-build.yml:7-13`；工作流清单。
- 影响：跨端编译错误只能在本地或发布时发现；原生轨道改动缺少自动验证；AGENTS 中“修改 workflow 必须把自身加入 paths”的规则没有被执行。
- 方向：为 Dart 核心变更增加“至少构建一个原生轨道”的任务；补 HarmonyOS HAP 与 Web 静态构建；修正 paths 并加入 workflow 自身。
- 修复状态（2026-12-03，I-02、I-55）：I-02 把 macOS 与 Windows 工作流的 `paths` 加入自身 workflow 文件。I-55 新增 `test/scripts/check_workflow_triggers.dart`，要求每个带 `paths` 过滤的工作流都把自身文件写进 `paths`，并要求每个工作流都有顶层 `name` 与 `on` 触发；该检查发现 `doc-sync-check.yml` 漏了自身路径，已补上，现在 9 个工作流全部通过。纯 Dart 改动触发原生构建、HarmonyOS 与 Web 构建仍未处理。

#### P1-19 命名与目录结构不统一

- 现象：34 个模块出现五种目录形态；Provider 有时在根目录、有时在 `providers/`；`lib/pages` 只剩 5 个文件、`lib/widgets` 只剩 3 个、`lib/ui/mobile` 只有 `.gitkeep`；`lib/config` 与 `lib/core/config` 同时存在；部分模块把界面模型放在 `features/*/models`。
- 证据：模块结构表；`find lib/pages lib/widgets lib/ui/mobile`；`lib/core/config` 与 `lib/config` 的文件清单。
- 影响：新人无法按统一规则找到代码；Agent 每次都要先判断该模块采用哪种布局；移动目录时容易留下旧入口。
- 方向：定义一份模块模板，迁移一个模块就统一一个；保留的公共目录必须在架构地图中写明职责，空的或只剩个位数文件的目录应合并。
- 修复状态（2026-12-03，I-41）：`lib/pages` 已删除：设置页 3 个文件迁入 `lib/features/settings/`，服务器配置页与服务器选择页这 2 个 13 行的薄转发页没有任何调用方，直接删除。`lib/ui/mobile`（只有 `.gitkeep`）删除。新增 `test/scripts/check_directory_layout.dart`，规定 `lib/` 顶层 8 个允许目录，并把 `lib/widgets` 作为待迁移项列出。`lib/widgets`（3 个文件）与 `lib/config` 的归属仍待处理。

#### P1-20 容器删除类请求体与上游定义不一致

- 现象：`lib/data/models/common_models.dart` 的 `BatchDelete` 只有 `ids`（整数列表），被当作容器镜像、网络、卷的删除请求体使用；上游 `dto.BatchDelete` 的字段是 `names`（字符串列表，`validate:"required"`）与 `force`、`taskID`，`ids` 字段不存在。`/containers/repo/del` 用的是 `dto.OperateByID`（`id` 为单个整数），客户端却发 `ids` 数组。
- 证据：`docs/OpenSource/1Panel/agent/app/dto/container.go:292-296`；`agent/app/api/v2/container.go:743-757`（DeleteNetwork 绑定 `dto.BatchDelete`）；`agent/app/api/v2/image.go:150-163`；`agent/app/api/v2/image_repo.go:106-112`（`dto.OperateByID`）；`lib/api/v2/container_v2.dart` 的 `removeImage`、`deleteNetwork`、`deleteVolume`、`deleteRepo`；`test/integration/container_e2e_test.dart` 原有兜底路径注释“真实端点期望 `{names: [...]}`”。
- 影响：镜像、网络、卷删除在真实面板上会因缺少必填 `names` 而校验失败；镜像仓库删除的请求体整体不匹配；测试里的兜底路径把问题掩盖成“偶发失败”。
- 方向：让 API 客户端按上游 Go 结构体发送请求体，模型层不再用一个 `ids` 结构体承担两种接口定义；删除已经无人调用的旧路径。
- 修复状态（2026-12-03，I-50、I-75）：I-50 把容器镜像、网络、卷的删除改为发送 `{names, force}`；容器模块里按整数解析镜像标识的 `deleteImage` 改为按名称调用；`container_e2e_test` 的网络清理去掉 `ids` 主路径与兜底路径。`deleteRepo` 仍需改为单个 `id`，因为调用方 `features/containers/tabs/repos_tab.dart` 有在途改动。I-75 修正数据库删除：`/databases/del` 上游要求 `{id, type, database}`，客户端只发 `{id}`；而且 MySQL 族、PostgreSQL 族与 MongoDB 走三个不同端点。现在由 `DatabaseV2Api.deleteDatabase(DatabaseDeleteRequest)` 按类型转到已有的分类型方法，仓库与服务改为接收 `DatabaseListItem`，原生写通道与集成测试同步更新。

### P2

#### P2-1 客户端身份与版本常量过期

- 现象：`ApiConstants.appVersion` 与 `userAgent` 仍是 `1.0.0` 和 `1Panel-Flutter-App/1.0.0`，而应用版本是 `0.6.2+1`、品牌是 KenPanel；`isDebugMode` 恒为 `true`。
- 证据：`lib/core/config/api_constants.dart:11`、`:24-26`。
- 影响：面板侧日志里的客户端版本不可信；调试开关无法按构建类型变化。
- 方向：从 `package_info_plus` 与构建注入读取版本与品牌；删除恒真调试常量。
- 修复状态（2026-12-03，I-19）：删除未使用的 `apiVersion`、`isDebugMode`、`maxRetryAttempts`、`retryDelay`、`appName`、`appVersion`；`userAgent` 从 `1Panel-Flutter-App/1.0.0` 改为 `KenPanel`。版本号注入仍未实现，当前 User-Agent 不携带版本。

#### P2-2 国际化规模大且仍有漂移

- 现象：中英各 4,377 个键，生成文件 53,973 行已提交；`app_zh.arb` 中有 486 个值重复出现，共涉及 1,498 个键；功能层仍有 361 处中文字符串，绝大多数是日志，少量是异常文案；存在 `isZh ? ... : ...` 的手动分支。
- 证据：`lib/l10n/app_zh.arb`；功能层中文字面量统计；`lib/features/server/panels/dpanel_module_sections.dart` 等手动分支。
- 影响：改文案要改多处；英文环境可能看到中文；生成文件产生大体积 diff。
- 方向：合并重复文案为参数化键；把用户可见的中文异常迁入 l10n；日志中文保留，但明确区分“日志文案”与“界面文案”；生成文件继续提交或改为 CI 生成，二选一并固定。

#### P2-3 无用代码与残留目录

- 现象：`PlatformAdaptiveShellPage` 无任何实例化；`lib/core/i18n/app_localizations.dart` 219 行无引用；`ApiPaths` 只有 1 处使用；`SnapshotV2Api` 没有 Manager 入口；`operations_center` 有占位页。
- 证据：引用统计；`lib/core/i18n/app_localizations.dart`；`lib/core/config/api_constants.dart` 的 `ApiPaths`；`lib/api/v2/snapshot_v2.dart`；`lib/features/operations_center/pages/stage_one_module_placeholder_page.dart`。
- 影响：阅读者会误以为这些是现行实现；搜索与索引被污染。
- 方向：确认无调用后删除；删除前在台账记录替代关系；把“是否有引用”纳入评审清单。
- 修复状态（2026-12-03，I-01、I-05）：已删除 `PlatformAdaptiveShellPage`（原始 726 行，0 处实例化）、`lib/core/i18n/app_localizations.dart`（219 行，0 引用）与 `ApiPaths`（唯一调用已改为路径字面量）；I-05 已把 `SnapshotV2Api` 的唯一测试迁移到 `SettingV2Api` 并删除该客户端。

#### P2-4 无障碍与性能缺少可执行基线

- 现象：功能层只有 19 个文件使用 `Semantics`；测试中只有 1 个文件涉及无障碍；没有性能预算或启动耗时基线；列表大量使用 `CircularProgressIndicator`（103 处）而骨架屏只有 24 处。
- 证据：`grep` 统计；`lib/shared/widgets/app_skeleton.dart`；`test/` 目录。
- 影响：无障碍与性能问题只能在用户反馈后修复；不同模块加载体验不一致。
- 方向：按 `flutter-a11y-audit` 的检查项建立页面清单；补语义标签与 48×48 触控目标测试；加载态统一使用骨架屏；建立启动与页面切换耗时基线。

#### P2-5 缓存与离线能力没有统一策略

- 现象：`BaseComponent` 提供 5 分钟内存缓存，但只有 7 个服务继承它；监控模块有独立的 Hive 本地数据源；其他仓库基本不做缓存；README 与路线图提到离线缓存，代码中没有统一实现。
- 证据：`lib/core/services/base_component.dart:20-30`；`lib/features/monitoring/data/datasources/monitor_local_datasource.dart`；各仓库实现。
- 影响：断网、切服务器、返回页面时行为不一致；重复请求多。
- 方向：先明确哪些数据允许缓存、缓存多久、失效条件；把缓存能力放到 Repository 层；删除没有真实调用方的缓存接口。
- 修复状态（2026-12-03，I-43、I-44）：I-43 修好 `GroupService` 的分组缓存：6 处调用方原本各建实例、各持一份缓存，且缓存键不含服务器标识，切换服务器后会读到上一台服务器的分组；现在全实例共享一份缓存，键包含「服务器标识 + 作用域 + 类型」，改动分组后按后缀清掉所有服务器的同名条目，服务器标识通过可注入的 `GroupServerKeyProvider` 读取，新增 3 项单元测试。I-44 核查 `BaseComponent` 后发现缓存、权限解析与生命周期钩子都没有真实调用方：缓存只在它自己的测试里出现，7 个继承服务里零处调用；权限解析零处传入；`init` 与 `dispose` 零处调用。这些能力已删除，继承服务同步去掉 `permissionResolver` 参数，过时的测试文件删除。监控模块的 Hive 本地数据源与其他仓库的缓存策略仍未统一。

#### P2-6 提交规范与本地钩子没有真正执行

- 现象：仓库有 `.githooks/commit-msg`，但 `core.hooksPath` 未配置；该钩子要求中英双语正文，最近提交中没有出现双语块；`git add -A` 在单主干多会话并行时容易把他人改动带入提交。
- 证据：`.githooks/`；`git config core.hooksPath`；最近提交样本。
- 影响：提交历史无法稳定作为变更依据；多 Agent 并行时容易误提交。
- 方向：安装并验证钩子；把“按模块分组提交、显式路径 add”写入 Agent 操作模板；在 CI 校验提交信息格式。
- 修复状态（2026-12-03，I-32）：`core.hooksPath` 已设为 `.githooks`；`commit-msg` 改为只校验提交头且不再注入双语块；新增 `test/scripts/check_commit_messages.dart` 接入 CI，默认复查最近 10 条提交；端到端验证不合规提交头被拒绝、合规提交头通过。`git add -A` 禁令已在 `AGENTS.md`「按模块或类别分组提交」中。

## 6. 目标形态

目标形态要让下面八条成为可检查的事实，目录整洁只是伴随结果。每条都对应现有问题，实施时按批次推进，不做一次性大迁移。

### 6.1 每个业务概念只有一份权威实现

- 模型：一个业务实体一个文件，一个类；API 客户端不再定义模型；序列化方式全仓统一。
- 接口约定：信封、分页、错误、空值处理只有一个入口；各客户端不再私有解包。
- 配置：超时、重试、路径前缀、应用身份、版本从单一配置读取。
- 状态：一个模块的状态只在一个作用域创建；路由不创建模块级 Provider。

### 6.2 模块边界单向且可独立理解

- 目标依赖图：`shell -> feature -> state -> service -> repository -> api`，`shared` 与 `core` 不反向依赖 `features`。
- `shell` 只做组合与导航；共享页面骨架、服务器上下文、路由工具放在 `shared` 或 `core`。
- 每个功能模块使用同一目录模板，模板固定为 `pages/`、`widgets/`、`providers/`、`services/`、`models/`（没有内容的目录不创建）。
- 模块之间禁止直接 import 内部实现；需要共享时上移到 `shared`。

### 6.3 新增模块的改动范围固定且可核对

模块清单成为单一来源，至少包含：标识、标签、图标、强调色、主路由、是否可固定、需要服务器、面板支持、原生入口标识。Dart 侧从清单生成或校验，四套原生轨道只消费稳定标识。新增模块的标准改动范围应能在评审清单中逐项勾选。

### 6.4 状态有明确所有权

- 应用级、连接级、模块级、页面级四档状态有清单，写明创建者与销毁时机。
- 连接相关的 Provider 在服务器切换时整体重建，这一点保留；但重建路径只有一条，不能在三个入口各自处理。
- 复杂模块的状态按业务域分成多个对象，单个对象不超过两个业务域。

### 6.5 表现层多轨但业务单轨

- 原生轨道只承担展示与平台能力接入，不复制业务规则。
- 原生轨道通过稳定的读通道获取“界面所需的视图数据”，不直接编排多个 Service。
- Dart 侧为原生轨道提供视图数据约定，通道返回结构与业务模型解耦。
- 每条轨道有明确的功能范围与验收清单，未覆盖的能力在界面上明确标出，不静默缺失。

### 6.6 文档三层且各司其职

- 现行事实：`AGENTS.md`、架构地图、阶段总计划、少量操作指南。
- 历史证据：模块设计文档、审计报告、复盘，统一归档并标注不再维护。
- 自动生成：API 覆盖、模型清单、模块清单、文档索引，由脚本产出，不手写。
- 所有数字类声明必须能追溯到脚本输出或 Git 提交。

### 6.7 规则可以机器执行

现有守卫脚本是很好的起点，需要补上：

- CI 中强制执行 analyze、行数上限、分层 import、SnackBar/Dio 禁令。
- 500 与 800 行推荐阈值纳入告警，1500 行强制上限继续阻断。
- 模型与 API 客户端的重复类检查。
- 模块清单完整性检查：枚举、路由、注册表、面板分区是否一致。
- 文档数字校验：README 与 CLAUDE 的模型数、客户端数、模块数从脚本读取。
- 提交信息格式检查。

### 6.8 删除优先于新增

每引入一个新标准实现，必须同时列出旧调用方、迁移计划与删除条件。禁止新旧体系长期并存。删除前做一次“删除测试”：如果删掉这层抽象，复杂度是消失还是扩散到调用方？只有真正封装复杂性的抽象才保留。

## 7. 治理路线

路线按“先恢复可信基线，再收敛结构，最后建立防回归”推进。每一批都沿用仓库已有的八步闭环：理解需求、设计用例、准备基线、开发、单元、集成、文档回写、提交。每批独立提交，不把多个主题混在一起。

### 阶段 A：恢复可信基线（建议 1 到 2 周）

| 批次 | 内容 | 验收 |
| --- | --- | --- |
| A1 | 把工作区改动按任务线分组提交或隔离，更新台账到真实状态 | `git status` 干净；台账状态与提交一一对应 |
| A2 | 修复 CI analyze 退出码；把两个架构守卫加入 CI；固定 Flutter 版本 | CI 能因静态问题与守卫失败而红 |
| A3 | 诚实化测试门禁：缺密钥改为 `skip`；集成测试单独任务；补覆盖率报告与阈值 | 测试报告能区分“没跑”与“通过”；覆盖率可追溯 |
| A4 | 删除确认无用的代码与依赖：`PlatformAdaptiveShellPage`、`core/i18n` 残留、`ApiPaths`、`SnapshotV2Api`、Retrofit/Freezed 依赖 | 引用为零；依赖清单与代码一致 |
| A5 | 文档单一来源声明：归档 30 份过期文档，README/CLAUDE 数字改为脚本生成或修正 | 只保留一份现行状态源；数字与代码一致 |

阶段 A 结束时，应该能做到：拉取代码、运行一条命令、得到可信的通过与失败结果。

### 阶段 B：收敛核心结构（建议 2 到 6 周）

| 批次 | 内容 | 验收 |
| --- | --- | --- |
| B1 | 把 shell 的共享页面骨架、服务器上下文、路由工具上移到 `shared` 或 `core` | 功能模块不再 import `features/shell` 内部实现；循环依赖清零 |
| B2 | 统一 Repository 与 Service 的职责；禁止 Service 与 Widget 直接取客户端或会话 | 每个模块的数据入口只有一条 |
| B3 | 完成信封解包迁移，删除私有解包；补接口约定测试 | `api/v2` 中私有解包为 0；四种信封场景有测试 |
| B4 | 选择一个模块完成模型单一来源迁移，再复制到其余模块 | 该模块无重复类；序列化方式统一 |
| B5 | 按业务域分离容器、监控、安全三个超大 Provider | 单 Provider 不超过两个业务域；测试可独立运行 |
| B6 | 建立模块清单单一来源，Dart 与四套原生入口从清单校验 | 新增模块的改动点可以在清单中逐项核对 |
| B7 | 合并 macOS 与 Windows 桌面壳内容页；删除平板重复分支 | 同一交互只有一处实现 |
| B8 | 建立超时与重试单一策略表 | 端点级例外有记录与理由；重试覆盖幂等写操作 |

阶段 B 结束时，应该能做到：改一个业务概念，主要只改一个模块；新增模块不会漏登记；同一页面从不同入口进入行为一致。

### 阶段 C：建立防回归与体验基线（建议 6 到 12 周）

| 批次 | 内容 | 验收 |
| --- | --- | --- |
| C1 | 启用严格静态检查；把 500/800 行阈值、设计令牌、日志规范纳入守卫 | 规则由 CI 执行，不靠人工记忆 |
| C2 | 扩充 golden 与关键页面 UI 测试；覆盖率按目录设阈值 | 关键视觉与交互有自动保护 |
| C3 | 原生轨道视图数据约定与验收清单；补无障碍与性能基线 | 每条轨道有可重复的功能与体验验收 |
| C4 | macOS/HarmonyOS 凭据加密；高危连接选项显式确认 | 凭据不以明文保存；风险可追溯 |
| C5 | 接入崩溃上报与日志集中化；补 Web 日志持久化与 IPv6 脱敏 | 线上问题有可定位证据 |
| C6 | 仓库瘦身：技能资产分发方式、根目录清理、设计稿归档 | 克隆与检索成本下降；根目录无临时文件 |

阶段 C 的目标是建立持续改进机制：每轮功能迭代都同时完成一次治理小批次，避免再次积累。

## 8. 需要你决定的事项

以下问题涉及产品范围或安全取舍，无法由代码审查单方面给出答案。建议在阶段 A 结束前给出方向，避免治理路线走到一半再改目标。

| 编号 | 问题 | 选项与影响 |
| --- | --- | --- |
| D1 | 原生 UI 轨道要覆盖到什么程度 | 继续四套全模块覆盖，成本最高但体验最统一；或限定 Windows 与 Apple 的重点模块，HarmonyOS 以混合宿主为主；或只保留 Apple 原生、其他平台用 MDUI3 |
| D2 | 容器与编排两个模块是否合并 | 当前两者互相 import，业务都围绕 Docker；合并可减少一套入口与状态，但会影响模块习惯与原生入口 |
| D3 | DPanel 的目标能力 | 只保留概览与容器，还是补齐网站、数据库等；这决定 DPanel 是否值得继续独立建设 |
| D4 | 模型序列化统一到哪种方式 | 代码生成（json_serializable）适合大量模型与默认值处理；手写适合极少数特殊结构。建议代码生成为主，但需要一次迁移成本 |
| D5 | 静态门禁如何处理 505 项存量问题 | 一次清零，或建立数量棘轮逐步下降；后者对并行开发更友好 |
| D6 | macOS 与 HarmonyOS 凭据如何保存 | 系统密钥库、加密文件、或维持明文文件并明确风险；这会影响老用户升级与备份恢复 |
| D7 | 是否接入崩溃上报 | 需要选择服务、脱敏范围与隐私政策更新；不接入则线上问题只能靠用户反馈 |
| D8 | Web 轨道是否继续作为一等目标 | 继续则要补 CI、日志持久化与浏览器兼容测试；否则应缩减投入并在文档中说明 |
| D9 | 版本号策略 | 客户端语义化版本，还是与 1Panel 版本同步；当前是客户端语义化版本 |
| D10 | 文档归档与删除权限 | 是否允许把过期路线图、复盘、旧审计报告移入归档目录并从主索引移除 |
| D11 | 三条未接线原生通道的处理 | `onepanel/windows_bridge`、`onepanel/macos_shell`、`onepanel/macos_appearance` 的原生侧已有处理器、Dart 侧无调用方：接线到界面，或两侧一起删除 |
| D12 | 文档里两种模块口径的措辞 | 「34 个 V2 API 模块」与「33 个功能模块目录」是否需要长期维持两种说法，或改为统一术语 |
| D13 | 证书健康度的配色 | 网站证书列表页用主色与第三色表示健康与临近到期，站点 SSL 页用语义色 `success` 与 `warning`；两页是否统一为一套配色 |

## 9. 术语表

给经验不多的读者。所有 identifier 保持英文原名。

| 术语 | 含义 |
| --- | --- |
| Flutter | Google 的跨平台界面框架，一套 Dart 代码可编译到 Android、iOS、桌面与 Web |
| Dart | Flutter 使用的编程语言 |
| Widget | Flutter 的界面单元，页面、按钮、布局都是 Widget |
| Provider / ChangeNotifier | 本项目使用的状态管理方式。Provider 持有数据并通知界面重建，ChangeNotifier 是通知机制 |
| State / Service / Repository | 状态层管界面状态，Service 管业务规则，Repository 管数据来源。三者职责在本文多处讨论 |
| Dio / DioClient | Dio 是 HTTP 客户端库；DioClient 是项目对 Dio 的封装，统一签名、重试、日志与异常 |
| 拦截器 | Dio 在请求前后插入的处理环节，本项目有认证、业务码、重试、日志四个 |
| API 客户端 | `lib/api/v2` 下按模块编写的手写类，每个方法对应一个面板接口 |
| 功能模块 | `lib/features` 下的一级目录，共 33 个，每个目录是一个业务能力的代码集合 |
| V2 API 模块 | 1Panel 服务端按业务划分的接口分组，共 34 个，一个功能模块可能用到多个 V2 API 模块 |
| 信封 | 1Panel 响应外层的 `{code, message, data}` 结构 |
| PanelAdapter / PanelSession | 多面板适配接口。Adapter 创建会话，Session 提供该面板的能力 |
| MDUI3 / M3E | Material Design 3 与 Material 3 Expressive，本项目 Flutter 界面的设计基线 |
| 液态玻璃 / Liquid Glass | Apple 的玻璃质感视觉风格，本项目作为一个可选渲染模式 |
| SwiftUI / WinUI3 / ArkUI | Apple、Windows、HarmonyOS 的原生界面框架 |
| Headless 引擎 | 只运行 Flutter 业务引擎、不渲染 Flutter 界面的模式，供原生宿主调用 Dart 业务 |
| MethodChannel | Flutter 与原生代码互相调用的通道 |
| Facade | 门面，用一个简单接口封装平台能力，例如 `PlatformFileService` |
| ARB / l10n | Flutter 的国际化资源格式与本地化机制 |
| Golden test | 把界面渲染成图片与基准图比较的测试 |
| 路由 / RouteRegistry | 把 URL 或路由名映射到页面的机制；本项目已收敛到注册表 |
| 单一事实来源 | 同一业务规则、数据定义或配置只有一个权威位置 |
| 深模块 | 接口简单、内部封装复杂逻辑的模块；反面是只做转发的浅模块 |
| 删除测试 | 假设删除某层抽象，观察复杂度是消失还是转移到调用方，用来判断抽象是否值得保留 |
| CI | 持续集成，代码提交后自动运行检查与构建 |
| 覆盖率 | 测试执行到的代码比例，不等于行为正确，但能暴露完全没测的部分 |
| 依赖覆盖 / dependency_overrides | 强制指定某个依赖版本或本地路径，用来绕开版本冲突或适配特定平台 |

## 10. 审查方法与证据

### 10.1 方法

1. 用 Git、文件统计与目录扫描建立事实基线：提交历史、工作区状态、代码规模、文件规模分布、依赖清单。
2. 用静态脚本统计 import 关系、模块耦合、重复类、代码模式与平台规模，输出保存在本地 `architecture-review-20261203/`（该目录被 `.gitignore` 的 `architecture-review-*` 规则忽略，不进入版本控制）。
3. 按四条主线并行阅读：API 与数据层、功能与状态/UI、核心基础设施与平台、测试工具链与文档治理。
4. 对高影响结论做二次核对：直接打开对应文件确认行号与上下文，避免仅凭脚本统计下结论。
5. 对无法验证的内容明确标注。构建、测试、代码生成没有在当前工作区运行。

### 10.2 关键证据位置

| 主题 | 证据 |
| --- | --- |
| 工作区状态 | `git status --porcelain`、`git diff --numstat` |
| 代码规模 | 本地扫描脚本输出 `architecture-review-20261203/metrics.md` |
| 模块耦合 | 同一目录下 `structure.json` 与 `metrics.json` |
| 文档盘点 | 同一目录下 `doc_inventory.md` |
| 静态门禁 | `test/scripts/check_flutter_ui_guards.dart`、`.github/workflows/flutter-ci.yml:56` |
| 台账状态 | `docs/development/modules/阶段总计划.md` 的批次表与验证命令 |
| 文档矛盾 | README、CLAUDE、`docs/CODE_WIKI.md`、`api_coverage.md`、`archive/module_planning_index.md` |
| 平台规模 | 本地扫描 `platform_totals` |

### 10.3 本地证据目录

`architecture-review-20261203/` 包含：

- `scan.py`：代码规模、import 关系、重复类、模式统计。
- `structure.py`：仓库、Provider、Service、路由的结构统计。
- `doc_inventory.py`：文档清单与修改时间。
- `metrics.md`、`metrics.json`：扫描结果。
- `structure.json`：结构数据。
- `doc_inventory.md`、`doc_inventory.json`：文档盘点。
- `evidence.md`：关键命令、结果与文件位置索引。

这些文件是本报告的原始依据，不属于交付文档，也不进入 Git。

### 10.4 已知局限

- 静态统计会受正则口径影响，例如“中文固定字符串”包含日志文案，“重复类”包含私有内部类；报告只采用经过抽样核对的结论。
- 台账中的历史验证结果没有被重新执行，不能证明当前工作区仍然通过。
- 端点数量、模型数量、覆盖率等数字存在不同统计口径，报告中已尽量说明来源。
- 原生轨道的实际运行效果、Web 浏览器兼容性、真实面板行为没有被本次审查覆盖。

## 11. 建议的下一步

1. 先处理 P0-1：把工作区改动分组提交，恢复可验证基线。
2. 再处理 P0-2 与 P0-3：让静态检查与测试门禁真正能失败。
3. 用阶段 A 的五个批次完成“可信基线”，再进入结构治理。
4. 在进入阶段 B 前，先回答第 8 章中 D1、D2、D4、D6 四个问题，它们会改变治理范围。
5. 每完成一批，回来更新本报告与架构地图中的对应事实，不把文档留在旧状态。
