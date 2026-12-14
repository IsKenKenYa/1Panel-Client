# KenPanel 架构地图与数据流

> 配套主报告：[项目全景与架构体检报告](architecture_audit_20261203.md)。
> 本文回答四个问题：系统由哪些部分组成、一次操作如何穿过各层、状态由谁持有、多端界面如何共享同一套业务。
> 记录日期：2026-12-13。代码基线：`architecture-governance-20261203` 分支 HEAD `8110ca43`，工作区干净。

## 1. 系统边界

KenPanel 是纯客户端，没有自有服务端。它直接连接用户已有的 Linux 面板，因此“后端”就是面板的 HTTP 接口。

```mermaid
flowchart LR
  User[用户] --> App[KenPanel 客户端]
  App -->|HTTPS 或 HTTP<br/>1Panel HMAC-SHA256 签名| OnePanel[1Panel V2 面板]
  App -->|HTTPS<br/>Bearer accessToken| DPanel[DPanel 面板]
  App -->|HTTPS| GitHub[GitHub Releases 接口]
  Browser[浏览器] -->|静态资源| CDN[Cloudflare Workers Static Assets]
  CDN --> App
```

三类外部依赖分别对应三套访问方式：

| 外部系统 | 访问代码 | 认证方式 | 备注 |
| --- | --- | --- | --- |
| 1Panel V2 | `lib/api/v2/` + `lib/core/network/dio_client.dart` | 请求头 `1Panel-Token` 与 `1Panel-Timestamp`，值为 `HMAC-SHA256(API Key, "1panel:" + 秒级时间戳)` | 接口定义以上游 `swagger.json` 为准，只能读取 |
| DPanel | `lib/data/panels/dpanel_adapter.dart` | 账号登录换取 `accessToken`，请求头 `X-DPanel-Authorization: Bearer ...` | 走独立 `DPanelSession`，与 1Panel 不共享客户端 |
| GitHub | `lib/api/github/github_release_api.dart` | 无面板凭据 | 只用于应用内更新检查 |

## 2. 分层结构

仓库规范要求六层。实际代码里能看到这六层，但层与层之间存在几处反向依赖和职责重叠，图中用虚线标出。下文行数默认使用非空非注释的逻辑行；需要与编辑器行号对应时会另注“原始行”。

```mermaid
flowchart TD
  subgraph P[表现层]
    Pages[features/*/pages 与根级页面]
    Widgets[features/*/widgets 与 shared/widgets]
    Shells[features/shell 与 ui/desktop、ui/tablet]
    Native[SwiftUI / WinUI3 / ArkUI 原生界面]
  end
  subgraph S[状态层]
    Providers[features/*/providers 与 controllers]
  end
  subgraph B[业务层]
    Services[features/*/services]
    FeatureModels[features/*/models 的界面参数与草稿]
  end
  subgraph D[数据层]
    Repos[data/repositories]
    Models[data/models]
  end
  subgraph A[接口与基础设施层]
    Api[api/v2 的 35 个客户端]
    Network[core/network 的 DioClient 与拦截器]
    Storage[core/storage]
    Channel[core/channel 原生桥接]
    Platform[core/platform 平台能力 facade]
  end
  subgraph C[核心配置层]
    Routes[config 路由与 ui/routing 注册表]
    Theme[core/theme]
    L10n[lib/l10n]
    Logger[core/services/logger]
  end
  Pages --> Providers
  Widgets --> Providers
  Shells --> Pages
  Native -.->|MethodChannel| Channel
  Providers --> Services
  Services --> Repos
  Services --> FeatureModels
  Repos --> Api
  Api --> Network
  Network --> Panel[(面板接口)]
  Channel -.->|反向 import 140 处| Services
  Channel --> Platform
  Pages --> Theme
  Pages --> L10n
  Providers --> Logger
```

### 2.1 各层职责

| 层 | 目录 | 当前职责 | 规模（非生成代码） |
| --- | --- | --- | --- |
| 表现层 | `lib/features/*/pages`、`lib/features/*/widgets`、`lib/shared/shell`、`lib/shared/widgets`、`lib/ui` | 页面、组件、壳共享设施、桌面与平板外壳 | `lib/features` 合计 127,734 行（含业务与状态）；shared 8,073 行；ui 2,035 行 |
| 状态层 | `lib/features/*/providers`、`controllers` | 加载、筛选、分页、错误、选择与开关状态；多数继承 `ChangeNotifier` 并混入 `SafeChangeNotifier` | 105 个 provider 文件、5 个 controller 文件 |
| 业务层 | `lib/features/*/services`、`lib/core/services` | 业务规则、参数组装、响应加工、跨接口编排 | `lib/features` 保留 5 个模块内服务文件（`ai_service`、`files_service`、`api_diagnostics_service`、`terminal_workbench_service`、`website_ssl_service`）；`lib/core/services` 下 82 个 Dart 文件，放被多个模块共用的业务服务，例如分组服务的 `group_service.dart` |
| 数据层 | `lib/data/repositories`、`lib/data/models` | 仓库负责取客户端与解析，仪表盘与主机列表接入只读短时缓存；模型 124 个文件 | 仓库 5,367 行；模型 35,800 行 |
| 接口与基础设施层 | `lib/api/v2`、`lib/api/github`、`lib/core/network`、`core/storage`、`core/channel`、`core/platform` | 手写 Dio 客户端；HTTP、认证、安全存储、平台桥接、平台能力 | 35 个客户端文件；core 28,980 行，其中 channel 单目录 16,878 行、65 个文件 |
| 核心配置层 | `lib/config`、`lib/core/theme`、`lib/l10n`、`lib/core/services/logger` | 路由、主题、国际化、日志 | 路由四文件 2,187 行；生成 l10n 56,272 行 |

### 2.2 依赖方向的真实情况

规则只允许 `表现 -> 状态 -> 业务/数据 -> 接口/基础设施`。静态统计显示三类问题：

- `lib/core` 反向依赖 `lib/features`：由 146 处降到 18 处，被核心层引用的无 UI 业务服务已按域迁入 `lib/core/services/<域>/`，模型迁入 `lib/data/models/`。剩余 18 处是界面层与状态层引用（`websites` 的 Provider 与页面、`runtimes` 与 `files` 的 Provider、`alert_types` 的国际化文案），需要改调用方式才能继续下降。
- Shell 双向枢纽已消除：`feature_to_shell` 由 158 降到 0，14 个共享设施迁入 `lib/shared/shell`，功能模块只依赖 shared 层。
- 业务模块之间的双向依赖已消除：编排子域整体并入 `lib/features/containers/orchestration/`，`containers` 与 `orchestration` 之间的 12 条互相 import 变为模块内部引用，横向依赖由 41 条边降到 9 条边。
- UI 层已不再直接 import `api/v2`，页面与组件都经 Service 或 Repository 取数。

## 3. 一次请求如何穿过各层

### 3.1 容器列表

以容器列表为例，真实调用链如下：

```mermaid
sequenceDiagram
  participant Page as containers_page.dart
  participant Provider as ContainersProvider
  participant Service as ContainerService
  participant Repo as ContainerRepository
  participant Api as ContainerV2Api
  participant Dio as DioClient
  participant Panel as 1Panel 面板
  Page->>Provider: 首屏加载 loadAll()
  Provider->>Provider: loadContainers() 置加载态
  Provider->>Service: listContainers()
  Service->>Service: 组装 PageContainer(page=1,pageSize=100,state=all)
  Service->>Repo: ensureApi()
  Repo->>Repo: 取当前连接的 API 客户端
  Service->>Api: searchContainers(request)
  Api->>Dio: POST /api/v2/containers/search
  Dio->>Dio: Auth 拦截器签名
  Dio->>Panel: HTTP 请求
  Panel-->>Dio: {code,message,data}
  Dio->>Dio: 业务码拦截、重试、日志脱敏
  Dio-->>Api: Response
  Api->>Api: ApiResponseParser 解包与 fromJson
  Api-->>Service: PageResult<ContainerInfo>
  Service-->>Provider: List<ContainerInfo>
  Provider->>Provider: notifyListeners()
  Provider-->>Page: 重建列表
```

关键代码位置：

| 步骤 | 位置 |
| --- | --- |
| 页面触发 | `lib/features/containers/containers_page.dart:117` |
| Provider | `lib/features/containers/containers_provider.dart:194` |
| Service 组装分页 | `lib/core/services/containers/container_service.dart` |
| Repository 取客户端 | `lib/data/repositories/container_repository.dart:15` |
| API 方法 | `lib/api/v2/container_v2.dart:98` |
| Dio 封装 | `lib/core/network/dio_client.dart:224` |
| 信封解包 | `lib/api/v2/api_response_parser.dart:155` |
| 模型 | `lib/data/models/container_models.dart:617` |

### 3.2 请求与响应约定

1Panel 所有响应都套一层 `{code, message, data}`；路由不存在时可能返回 HTTP 200 的 HTML 回退页。集中判定在 `lib/core/network/api_envelope.dart`：成功码 `200`、HTML 回退识别、`data` 解包。

请求失败会在 `DioClient` 内被转换成自定义异常：`EndpointNotFoundException`、`AuthException`、`ServerException`、`NetworkConnectionException` 等，统一继承 `NetworkException`。UI 不应直接看到 `DioException`；`ErrorMessageUtils` 负责把异常翻译成可展示文案。

跨层的条件判断一律用异常类型，不比对异常文本：

| 条件 | 异常类型 | 抛出位置 |
| --- | --- | --- |
| 没有选中服务器 | `NoServerConfiguredException`（继承 `NetworkConnectionException`） | `ApiClientManager` 等取客户端的位置 |
| 用户取消请求 | `isRequestCancelled(error)`（内部用 `CancelToken.isCancel`） | 由下载入口判断 |
| 目录不可下载 | `DirectoryDownloadNotSupportedException` | `FilesProvider.downloadFile` |

这三条各有门禁兜底（`check_no_server_magic_string`、`check_machine_coded_exceptions`），历史文本为 0 处。

### 3.3 状态与服务器切换

```mermaid
flowchart TD
  Main[main.dart 组合根] --> Global[全局控制器]
  Global --> Settings[AppSettingsController]
  Global --> Theme[ThemeController]
  Global --> AppLock[AppLockController]
  Global --> CurrentServer[CurrentServerController]
  Global --> Pinned[PinnedModulesController]
  Global --> Transfer[TransferManager]
  CurrentServer -->|当前服务器 id 与 revision| Connection[connectionServiceProviders]
  Connection --> Mon[MonitoringProvider 重建]
  Connection --> Dash[DashboardProvider 重建]
  Connection --> Web[WebsitesProvider 重建]
  Connection --> Apps[AppService 重建]
  CurrentServer --> ApiManager[ApiClientManager 单例]
  ApiManager --> Sessions[PanelRegistry 会话缓存]
```

状态分层现状：

| 状态范围 | 持有者 | 生命周期 | 备注 |
| --- | --- | --- | --- |
| 应用级设置 | `AppSettingsController`、`ThemeController`、`AppLockController` | 应用全程 | 存 SharedPreferences 或安全存储 |
| 当前服务器 | `CurrentServerController` | 应用全程 | 切换服务器时 revision 变化 |
| 连接相关业务状态 | `connectionServiceProviders()` 生成的 Provider | 随服务器 id/revision 重建 | 监控、仪表盘、网站、应用会被整体重建，已有数据与定时器随之丢弃 |
| 模块状态 | 各模块 Provider | 页面或模块外壳生命周期 | 路由入口与外壳入口可能各建一份实例 |
| 页面瞬时状态 | `StatefulWidget` 的 `setState` | 页面生命周期 | 全仓 527 处 `setState` |

这套结构能工作，但状态所有权没有单一清单：同一模块的 Provider 可能在路由表、模块注册表、页面内部各创建一次，作用域不同。`WebsiteTemplateProvider` 在路由表出现 4 次创建就是典型例子。

Provider 内部的读取与变更流程有三种写法并存，选择依据记录在 `architecture_decisions.md` 的 AD-04 与 AD-07：

| 写法 | 使用模块 | 说明 |
| --- | --- | --- |
| `AsyncStateNotifier` 混入 | 运行时、SSH、网站、日志等 | 只提供状态位与错误文案，流程由各 Provider 自己写 |
| 模块内基类 | 编排（`OrchestrationProviderBase`）、工具箱（`ToolboxSnapshotProvider`） | 把「置忙、记错、成功后重新读取」收进一份，两个基类形状不同，不合并 |
| 自建骨架 | 设置、数据库、AI、文件等 | 尚未迁移，推广方向待决策（T-B25） |

## 4. 多面板适配

多面板通过两个接口隔开：

- `PanelAdapter`：面板类型标识与 `open(ApiConfig)`，负责为一个连接创建会话。
- `PanelSession`：能力查询、连通性测试、指标读取；DPanel 额外暴露容器、镜像、网络、卷、Compose 的读取方法。

```mermaid
classDiagram
  class PanelAdapter {
    +String panelType
    +open(config, temporary) PanelSession
  }
  class PanelSession {
    +loadCapabilities() Map
    +testConnection() ServerConnectionResult
    +loadMetrics() ServerMetricsSnapshot
    +close()
  }
  class OnePanelAdapter
  class DPanelAdapter
  class DPanelSession
  PanelAdapter <|.. OnePanelAdapter
  PanelAdapter <|.. DPanelAdapter
  PanelSession <|.. OnePanelSession
  PanelSession <|.. DPanelSession
```

`PanelRegistry` 是会话缓存与适配器注册中心，`ApiClientManager` 负责 1Panel 各 API 客户端实例。

当前边界问题：

- 路由层直接 import `DPanelAdapter`，用具体适配器的常量判断面板类型（`lib/config/app_router.dart`）。UI 组合层认识具体面板实现。
- DPanel 页面在 Widget 内直接调用 `PanelSession`，绕过 Provider、Service、Repository（`lib/shared/panels/dpanel_module_sections.dart:86-116`），并且用 `_safeLoad` 把失败替换为空列表。
- DPanel 的能力范围只有概览与容器，其他模块由 1Panel 专用判断拦截。能力矩阵没有单一声明处，分散在路由、模块注册与面板分区文件里。

## 5. 多端界面如何组织

这是本项目最容易被低估的复杂度：同一个功能最多存在四套原生界面，另有一套 Flutter 基线，但共享一套 Dart 业务。

```mermaid
flowchart TD
  Core[Dart 共享业务<br/>状态/服务/仓库/模型/API]
  M1[Flutter MDUI3 界面<br/>Android、Linux、Web、各平台回退]
  M2[Flutter 液态玻璃界面<br/>Apple 上可选]
  M3[SwiftUI 原生界面<br/>iOS 与 macOS]
  M4[WinUI3 原生界面<br/>Windows]
  M5[ArkUI 原生界面<br/>HarmonyOS]
  Core --> M1
  Core --> M2
  Core --> M3
  Core --> M4
  Core --> M5
  M3 --> SharedApple[shared/apple_ui Swift Package]
```

| 轨道 | 入口 | 规模 | 数据来源 |
| --- | --- | --- | --- |
| Flutter MDUI3 | `lib/shared/shell`、`lib/ui`、`lib/features/*/pages` | Dart 功能层 12 万余行 | Dart Provider / Service |
| 液态玻璃 | 同一套 Dart 页面，`UIRenderMode.liquidGlass` 切铬件 | 与 MDUI3 共用页面 | 同上 |
| SwiftUI iOS | `ios/Runner/UI` | 80 个文件、22,748 行 | `NativeChannelManager` 读通道 |
| SwiftUI macOS | `macos/Runner/UI` | 70 个文件、18,510 行 | 同上，另有 macOS 外壳桥 |
| WinUI3 Windows | `windows/runner/native_host` | 77 个文件、30,710 行 | 同上，宿主进程内嵌 Flutter 引擎 |
| ArkUI HarmonyOS | `ohos/entry/src/main/ets/native_ui` | 94 个文件、27,545 行 | 同上，混合宿主 |

渲染模式在 `lib/core/theme/ui_render_mode.dart` 定义三档：`native`、`md3`、`liquidGlass`。`UIRenderPolicy` 决定当前平台允许哪一档；Windows 与 Apple 在缺少原生宿主时回退到 MDUI3。HarmonyOS 始终运行 Flutter 引擎，但由 ArkUI 承载主界面。

### 5.1 原生轨道如何拿到数据

原生层不直接访问面板 HTTP。界面通过平台通道请求 Dart 侧：

```mermaid
flowchart LR
  Swift[SwiftUI] -->|MethodChannel| Manager[NativeChannelManager]
  Win[WinUI3 C#] -->|MethodChannel| Manager
  Ark[ArkUI ArkTS] -->|MethodChannel| Manager
  Manager --> Read[读通道：按域分文件]
  Manager --> Write[写通道：原始 4,616 行单文件]
  Read --> Service[业务 Service / Repository]
  Write --> Service
  Service --> API[api/v2]
  API --> Panel[(面板)]
  Manager -. 少量通道 .-> Facade[PlatformFileService 等 facade]
```

读通道已按域分成多个文件（核心、数据浏览、主机运维、自动化、AI、虚拟化、运行态等），写通道仍是单文件。外壳分发 switch 共 314 个方法分支。

## 6. 模块地图

本文出现两种「模块」，含义不同，读文档时按下面的定义区分：

| 说法 | 含义 | 权威来源 |
| --- | --- | --- |
| 功能模块 | `lib/features` 下的一级目录，共 33 个 | `check_doc_metrics.dart` 的目录统计 |
| V2 API 模块 | 1Panel 服务端按业务划分的接口分组，共 58 个，对应 `lib/api/v2` 下的 35 个客户端文件 | `docs/OpenSource/1Panel/core/cmd/server/docs/swagger.json` 的分组 |

33 个功能模块全部位于 `lib/features`，按业务归属可以分成四组：

| 分组 | 模块 |
| --- | --- |
| 壳与连接 | `shell`、`server`、`onboarding`、`security`、`settings` |
| 核心运维 | `dashboard`、`containers`、`files`、`websites`、`apps`、`databases`、`ai`、`runtimes`、`monitoring`、`logs` |
| 扩展运维 | `firewall`、`backups`、`cronjobs`、`ssh`、`terminal`、`processes`、`host_assets`、`commands`、`script_library`、`toolbox`、`openresty`、`vm`、`orchestration`、`alert` |
| 辅助与占位 | `group`、`operations_center`、`security_gateway`、`app_update` |

登录与认证的界面由面板适配层（`server` 模块的 `PanelPresentation`）与 `security` 模块的会话面板承载，`lib/features/auth` 这套遗留实现的 5 个文件（1,150 行）在 I-57 删除。

模块规模前六：`websites` 11,255 行、`files` 10,832 行、`settings` 7,376 行、`ai` 7,478 行、`containers` 6,520 行、`runtimes` 5,914 行。

`lib/` 顶层允许 8 个目录：`api`、`config`、`core`、`data`、`features`、`l10n`、`shared`、`ui`。历史遗留的 `lib/pages`（5 个文件）已在 I-41 迁入所属模块并删除，`lib/ui/mobile`（只有 `.gitkeep`）同时删除。`lib/widgets` 的三个导航组件已在 I-237 迁入 `lib/features/shell/widgets/navigation` 并删除根级目录；`lib/pages`、`lib/ui/mobile` 与 `lib/widgets` 已加入回归黑名单，由 `test/scripts/check_directory_layout.dart` 拦截重新创建。

模块内部目录没有统一模板，共出现五种形态：

1. 标准四级：`providers/`、`services/`、`widgets/`、`pages/`，如 `backups`、`cronjobs`、`runtimes`。
2. Provider 在根目录：`ai_provider.dart`、`containers_provider.dart`、`settings_provider.dart`。
3. 使用 `controllers/` 与 `platform/` 代替 `providers/`：`shell`。
4. 自带数据层：`monitoring/data/datasources`、`monitoring/models`。
5. 全部平铺：`onboarding`、`operations_center`。

33 个功能模块里只有 9 个是壳内模块，其余通过路由进入。下表的登记点针对壳内模块；新增普通功能页面只需要路由常量与路由条目，若要在原生轨道提供入口，还需要改对应原生侧栏或模块枚举。

| 登记点 | 文件 | 现状 |
| --- | --- | --- |
| 模块枚举与展示元数据 | `shared/shell/models/client_module.dart` | 9 个壳内模块枚举值，图标、颜色、国际化标签、存储标识都在这一个文件 |
| 模块页构造 | `features/shell/module_registry.dart` | 集中注册 9 个壳内模块的页面与 Provider |
| 面板分区与入口 | `lib/shared/panels/one_panel_module_sections.dart`、`dpanel_module_sections.dart` | 两个文件合计 910 行 |
| 路由常量 | `config/app_route_constants.dart` | 144 个常量 |
| 路由条目 | `config/app_route_entries.dart` | 1,473 行，页面构造与 Provider 注入 |
| 壳内导航映射 | `shared/shell/shell_navigation.dart` | 路由到模块的映射 |
| 原生轨道入口 | iOS、macOS、Windows、HarmonyOS 各自的模块枚举或侧栏 | 四套 |

这套分散登记直接导致过真实缺陷：台账记录过“`kPinnableClientModules` 漏加 `ClientModule.vm`，虚拟机在界面上完全不可达”。这就是变更局部性不足的代价。

## 7. 单一来源清单

以下是当前真正承担单一来源职责的部件，后续治理应围绕它们收敛，避免再建平行实现。

| 概念 | 权威位置 | 现状 |
| --- | --- | --- |
| 接口信封 | `lib/core/network/api_envelope.dart` | 唯一成功码与 HTML 回退判定；统一解包入口在 `lib/api/v2/api_response_parser.dart`，仍有 39 处手工解信封，登记在 `envelope_unwrapping_baseline.txt` |
| API 路径前缀 | `lib/core/config/api_constants.dart` | `buildApiPath` 支撑 854 处调用；路径字符串本身分散在 35 个客户端 |
| 路由 | `lib/config/app_route_constants.dart` + `RouteRegistry` | 144 个常量，注册表集中；仍有 2 处字符串字面量路由 |
| 模块标识 | `shared/shell/models/client_module.dart` | 9 个壳内模块的枚举唯一，但展示元数据与面板能力也混在这个文件 |
| 主题与设计令牌 | `lib/core/theme/app_theme.dart`、`app_design_tokens.dart` | 单一主题入口；页面中仍有直接写颜色的 5 个文件 |
| 国际化 | `lib/l10n/app_en.arb`、`app_zh.arb` | 各 4,379 个键，两侧键集合一致（2026-12-04 复核）；生成文件已提交 |
| 日志 | `lib/core/services/logger/logger_service.dart` | `appLogger` 统一入口；`print` 与 `debugPrint` 为 0 |
| 平台能力 | `lib/core/platform/platform_capabilities.dart` | 能力查询集中；下载、媒体预览等 facade 仍只有单一平台实现 |
| 面板适配 | `lib/data/panels/panel_adapter.dart` | 接口很薄；具体会话实现各自独立 |
| 错误文案 | `lib/core/utils/error_message_utils.dart` | 界面状态字段只剩 `ai` 模块 5 处未迁移，登记在 `raw_error_strings_baseline.txt` |
| 空分页结果 | `lib/data/repositories/page_result_fallbacks.dart` | `emptyPageResult<T>()` 统一默认页信息；仓库层与服务层 36 处已迁移 |
| 跨层条件异常 | `lib/core/network/network_exceptions.dart`、`lib/core/network/request_cancel.dart`、`lib/features/files/files_exceptions.dart` | 未配置服务器、请求取消、目录不可下载三类条件按类型判断，文本 0 处 |
| 界面校验结果 | `lib/features/toolbox/providers/toolbox_device_issue.dart` | 工具箱设备页五类校验用枚举，页面穷尽 `switch` |
| 门禁清单 | `test/scripts/` 与 `guard_reference.md` | 18 个脚本接入 `unit` 与 CI，基线只允许下调 |
| 架构决策 | `docs/development/architecture_decisions.md` | 已定 6 条、待决策 5 条、已放弃 2 条 |
| 提示与状态组件 | `lib/shared/widgets/operations/*`、`snackbar_utils.dart` | 使用面较广；仍有页面自建空态与报错条 |

## 8. 构建与发布轮廓

| 目标 | 构建方式 | 产物 |
| --- | --- | --- |
| Android | Flutter + Gradle，tag 触发 | 按 ABI 分离的三个 APK |
| iOS | Xcode workspace | Runner.app / TestFlight |
| macOS | Xcode workspace | Runner.app |
| Windows | Flutter runner + WinUI3 原生宿主 | 原生宿主与 Flutter 资源 |
| Linux | Flutter Linux | 桌面程序 |
| HarmonyOS | Flutter-OH + DevEco | HAP |
| Web | Flutter Web + Cloudflare Workers | 静态站点 |

本机环境中的 Flutter 位于 `/Volumes/FXS100Pro/DevTools/Flutter/flutter`。本次只读审查没有执行构建与测试，原因与替代证据见主报告。

## 9. 阅读这套代码的顺序

对第一次进入仓库的人，建议按下面顺序阅读，每一步都能形成可验证的心智模型：

1. `lib/main.dart`：看应用如何启动、注入了哪些全局状态。
2. `lib/config/app_router.dart` 与 `lib/ui/routing/route_registry.dart`：看一个 URL 如何变成页面。
3. `lib/shared/shell/models/client_module.dart` 与 `module_registry.dart`：看模块如何被登记与打开。
4. 任选一个中等模块（推荐 `cronjobs`），按“页面 -> Provider -> Service -> Repository -> API”走一遍。
5. `lib/core/network/dio_client.dart` 与 `api_envelope.dart`：看请求与响应的统一处理。
6. `lib/core/channel/native_channel_manager.dart`：看原生界面如何请求 Dart。
7. `lib/data/panels/`：看第二个面板如何接入。
8. `test/scripts/test_runner.dart` 与 `docs/development/guard_reference.md`：看门禁到底检查什么、基线怎么维护。
9. `docs/development/architecture_decisions.md`：看已经定下的架构选择，以及哪些还在等决定。

## 10. 架构图维护约定

这份地图以当前代码为准，不描述理想状态。治理实施后，以下内容必须同步更新：

- 分层依赖统计与反向依赖数量。
- 模块目录模板与登记点数量。
- UI 轨道矩阵与原生轨道入口。
- 单一来源清单。

建议每完成一个治理批次，在同一提交中更新本文件对应表格，避免再次出现“文档描述与代码不一致”的情况。
