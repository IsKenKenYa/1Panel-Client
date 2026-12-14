# 治理任务池

> 配套主报告：[项目全景与架构体检报告](architecture_audit_20261203.md)
> 用途：把报告中的问题转成可领取、可验收、可独立提交的任务。任务编号固定，后续批次直接引用。
> 记录日期：2026-12-03。状态只有四种：`可开始`、`依赖中`、`待决策`、`已完成`。

## 使用规则

1. 一次只领取一个任务；任务内部的改动按模块分组提交，不把所有改动塞进一个提交。
2. 每个任务开始前先确认 `git status` 只包含本任务改动；发现其他会话的在途改动时不提交、不回退、不改动。
3. 每个任务必须走完仓库已有的八步闭环（需求、用例、基线、开发、单元、集成、文档、提交），并把命令与结果写回 `docs/development/modules/阶段总计划.md`。
4. 任务完成的标准是“旧实现已删除、调用方已迁移、门禁已通过”；只建立新抽象不算完成。
5. 任务范围之外发现的问题，登记到本文件，不顺手扩大当前提交。

## 不可做的改动

- 不做没有真实调用方的新抽象。
- 不做纯目录搬迁；目录调整必须同时解决一个具体问题。
- 不为减少行数牺牲可读性。
- 不合并语义不同、只是名字相似的概念。
- 不改变对外行为与数据兼容性；需要改变时先进入待决策。
- 不在同一个任务里同时改 Dart、原生轨道与发布流程。

## 阶段 A：恢复可信基线

### T-A01 分组提交在途改动

- 对应问题：P0-1。
- 前置：无。
- 状态：已完成（工作区在途改动已按主题分组提交）。
- 范围：164 个修改文件、3 个未跟踪文件。按主题分成 4 到 6 个提交：API 解包迁移与模型默认值、应用商店与应用详情界面、Shell 抽屉与移动导航、应用锁与设置、应用更新、测试与 golden。
- 验收：`git status` 干净；每个提交只包含一个主题；台账中 4 个 `in_progress` 批次更新为真实状态；提交后至少运行 `flutter analyze --no-pub lib` 与 `dart run test/scripts/test_runner.dart unit`，结果写入台账。
- 风险：部分改动互相依赖，无法完全分组。遇到这种情况，用临时工作树隔离，不在当前分支制造半成品提交。

### T-A02 修复 CI 静态分析门禁

- 对应问题：P0-2。
- 状态：已完成（本地验证；GitHub Actions 实跑待确认）。
- 完成内容：新增 `test/scripts/check_analyze_baseline.dart` 与 `test/scripts/analyze_baseline.txt`；错误立即失败，info、warning、error 分别不得超过基线；CI 的 analyze 步骤改为执行该脚本；增加“基线不允许上调”的对比步骤。I-09 与 I-10 已把基线从 473/32/0 逐级清零到 0/0/0。
- 验收：基线脚本正常时退出 0；全仓 `flutter analyze --no-pub` 当前为 0 info、0 warning、0 error，退出 0。
- 风险：CI 的 Ubuntu 环境需要一次实际运行来确认诊断数与本地一致；本地仍可直接改大基线文件。

### T-A03 架构守卫接入 CI 并固定工具版本

- 对应问题：P0-2、P1-12。
- 状态：已完成（本地验证；GitHub Actions 实跑待确认）。
- 完成内容：CI 的 analyze job 增加 `check_flutter_ui_guards.dart` 与 `check_harmony_design_guards.dart`；5 个 Flutter 工作流与 Android 发布工作流把 `flutter-version` 固定为 `3.44.9`，共 6 个文件、7 处；macOS 与 Windows 工作流的 `paths` 加入自身 workflow 文件。
- 验收：工作流 YAML 通过解析；两个守卫本地通过；`grep` 确认不再存在 `flutter-version: "3.x"`。
- 风险：CI 时间增加；尚未在 GitHub Actions 上实际运行验证。

### T-A04a 测试门禁状态与 CI UI 范围

- 对应问题：P0-3。
- 状态：已完成（本地验证；CI 实跑待确认）。
- 范围：`test_runner.dart` 的 `integration` 命令在未设置 `RUN_LIVE_API_TESTS` 时直接失败；`all` 命令在集成跳过时输出明确的“跳过”结果，不再只写“全量测试通过”；CI UI 任务改为执行 `test_runner ui`，覆盖本地可运行的 widget 套件，并保留 `test/ui` 全目录（含纯 Dart 用例），排除 live 集成档。
- 验收：`dart run test/scripts/test_runner.dart integration` 未设置环境变量时退出 1；`all` 在集成跳过时输出“集成测试已跳过”；CI UI 任务执行 `test/ui` 全目录与其余 widget 套件。
- 风险：UI 套件批量执行约 3 分钟，CI 时间会明显增加；套件包含 golden 测试，Ubuntu 上的字体与渲染差异尚未验证；集成测试工作流仍是手动且没有凭据，未纳入本轮。

### T-A04b 缺密钥早退改为测试声明层 skip

- 对应问题：P0-3。
- 状态：已完成（2026-12-03，迭代 I-14、I-15、I-16、I-17）。
- 完成内容：新增 `TestEnvConfig.skipLiveTests` 与 `skipDestructiveTests`；`test/api_client` 的 34 个文件全部改为声明层 `skip:`，`if (!hasApiKey)` 与 `if (!hasApiKey || ...)` 早退均为 0。
- 验收：关闭 live 与破坏性开关后，迁移文件通过 4 项、跳过 139 项；日志中 `NET:core.network` 出现 0 次；`unit` 门禁通过。
- 风险：写操作分类依赖人工判断；服务器不可用、测试数据缺失等动态跳过仍保留在测试体里；`test/debug` 目录还有 1 处同类守卫，不在本任务范围。

### T-A04c 统一 live 测试开关与配置来源

- 对应问题：P0-3。
- 状态：已完成（本地验证；CI 实跑待确认）。
- 完成内容：新增 `test/test_env_config.dart`，按“进程环境变量 > `.env` > 默认值”读取；`TestConfigManager`、`TestConfig` 与 `test_runner` 共用这份解析；`RUN_LIVE_API_TESTS` 与旧开关 `RUN_INTEGRATION_TESTS` 任一为真即启用 live 测试；runner 在启用 live 但缺少 `PANEL_BASE_URL` 或 `PANEL_API_KEY` 时直接失败。
- 验收：只设置 `.env` 或只设置进程环境变量时 runner 与测试行为一致；缺凭据时退出 1；`unit` 门禁通过。
- 风险：旧开关继续保留，两个名字仍会让新读者困惑；需要统一文档口径并记录退出条件。

### T-A04d 集成测试工作流凭据门禁

- 对应问题：P0-3。
- 状态：已完成（本地验证；GitHub Actions 实跑待确认）。
- 完成内容：`flutter-integration.yml` 改为执行 `test_runner integration`；新增凭据检查步骤，缺少 `PANEL_BASE_URL` 或 `PANEL_API_KEY` secrets 时直接失败；设置 live 开关与破坏性开关环境变量，并加 30 分钟超时。
- 验收：工作流 YAML 通过解析；缺凭据的 shell 分支退出 1；runner 的凭据检查在本地用占位 Key 时退出 1。
- 风险：仓库尚未配置这两个 secrets 时，手动工作流会明确失败；这属于配置缺失提示，可据此补齐 secrets。

### T-A04e 测试跳过数量统计

- 对应问题：P0-3。
- 状态：已完成（2026-12-03，迭代 I-08）。
- 完成内容：`test_runner` 在 unit、ui、integration 三类门禁结束时输出“通过 / 跳过 / 失败套件”统计；统计来自 `flutter test` 输出中的 `+N ~M` 进度计数。
- 验收：`unit` 输出“通过 1372 项、跳过 4 项、失败套件 0 个”；`ui` 输出“通过 651 项、跳过 0 项、失败套件 0 个”；集成门禁跳过时也输出统计行。
- 风险：统计依赖 `flutter test` 的进度输出格式；报告格式变化时要同步调整解析逻辑。

### T-A05 建立覆盖率基线

- 对应问题：P0-3、P1-17。
- 状态：已完成（2026-12-04，迭代 I-143 决策退役）。
- 完成内容：曾新增 `test/scripts/check_coverage_baseline.dart`、`test/scripts/coverage_baseline.txt` 与 `.github/workflows/flutter-coverage.yml`；2026-12-04 按人类决策整体退役，完成度改由「接口端点覆盖」与「页面用例覆盖」两个清单驱动，行覆盖率只在需要时手动查看。
- 验收：`flutter-coverage.yml`、`check_coverage_baseline.dart`、`coverage_baseline.txt` 已删除；`check_workflow_triggers` 通过（8 个工作流）；`guard_reference.md` 记录退役原因。
- 风险：行覆盖率仍能提示「某处改动没有被任何用例跑到」，退出门禁后需要靠评审与变更覆盖率展示脚本补位。

### T-A06 删除确认无用的代码与依赖

- 对应问题：P1-2、P1-12、P2-3。
- 状态：已完成（2026-12-03，迭代 I-01）。
- 完成内容：删除 `lib/features/shell/platform/platform_adaptive_shell_page.dart`、`lib/core/i18n/app_localizations.dart`、`ApiPaths`；删除 `retrofit`、`retrofit_generator`、`freezed`、`freezed_annotation`；`mockito` 移至 `dev_dependencies`。I-19 删除 `ApiConstants` 中未使用的 `apiVersion`、`isDebugMode`、`maxRetryAttempts`、`retryDelay`、`appName`、`appVersion`，并把 `userAgent` 改为 `KenPanel`。
- 保留项：`SnapshotV2Api` 已于 I-05 迁移唯一测试并删除；T-A06 全部完成。
- 验收：引用为零；`flutter analyze --no-pub lib` 无问题；两个守卫通过；定向测试 111 项通过、1 项跳过；`pub get` 移除 11 个不再被依赖的包。

### T-A07 文档状态源收口与归档

- 对应问题：P1-11。
- 状态：已完成（2026-12-03，迭代 I-18、I-24、I-25、I-26、I-28、I-29）。
- 完成内容：
  - 已建立 `docs/development/archive/`，并归档 36 份历史文档：`todo_wip.md`、`project_roadmap.md`、`module_planning_index.md`、`module-adapter-deep-analysis.md`、`module-feature-planning.md`、`30day_retrospective.md`、`dual_track_audit_report.md`、`doc_sync_report.md`、`release_candidate_review.md`、`regression_report_round1.md`、`regression_report_round2.md`、`api_mapping.md`、`ui_design_specification.md`、`material_you_design_guide.md`、`data_model_design.md`、`s2_route_cleanup_list.md`、`api_coverage.md`、`s2_module_completion_list.md`、`s2_regression_results.md`、`s2_risk_residual_list.md`、`governance_sync_record.md`、`ui_flow_design.md`、`ui_revamp_notes.md`、`windows_interaction_capabilities.md`、`requirements_analysis.md`、`api_adapter_report.md`、`apple_native_split_design.md`、`apple_semantic_alignment_v1.md`、`ci_run_manual.md`、`code_review_process.md`、`exception_approval_template.md`、`native_ui_adaptation_workflow.md`、`panel_infrastructure_handoff.md`、`platform_matrix_status.md`、`requirement_tracking_matrix.md`、`ui_api_gap_review.md`，顶部均加“仅历史参考”标注。
  - `docs/en/TESTING.md` 与 `docs/zh-CN/TESTING.md` 已更新为当前测试门禁说明，继续作为现行文档。
  - `docs/CODE_WIKI.md` 的 MD5 描述已改为 HMAC-SHA256。
  - 保留现行文档：`AGENTS.md`、`architecture_map.md`、`architecture_audit_20261203.md`、`governance_backlog.md`、`documentation_map.md`、`阶段总计划.md`、平台构建指南。
- 验收：`docs/development` 顶层只剩现行文档与 `archive/`；每份归档文档顶部有标注；主索引只指向现行文档。
- 风险：历史证据仍有引用价值，归档不删除内容。

### T-A08 README 与 CLAUDE 数字修正

- 对应问题：P1-11。
- 状态：已完成（2026-12-03，迭代 I-12）；T-A07 的文档状态源收口仍需单独完成。
- 完成内容：README、README.zh 与 CLAUDE 中的模型数从 77 改为 135，模块数从 33 改为 34，端点描述改为 870+ 个不同路径与 1,029 处调用；删除 Retrofit 生成客户端的描述，改为 Dio 客户端。
- 验收：README 与 CLAUDE 中的数字与脚本输出一致；不再出现 Retrofit 描述。
- 风险：对外文案变化，需要同步英文 README；已同步。数字口径由 `buildApiPath` 调用统计得出，后续端点增加时需要更新。

### T-A09 仓库卫生清理

- 对应问题：P1-16、P2-6。
- 状态：待决策（日志与根目录分析文档已清理；`design` 与 `技术图` 的归属待决定）。
- 完成内容：删除根目录 55 个 `flutter_*.log` 与 `analyze-output.txt`；`module-adapter-deep-analysis.md`、`module-feature-planning.md` 移入 `docs/development/archive/` 并加历史标注；确认 `.zcode-middle-result/` 与 `.harmony-probe/` 已被忽略。
- 剩余范围：`技术图/` 与 `design/` 明确归属；`git status --ignored` 中仍有其他临时产物需要逐项确认。
- 验收：根目录只剩项目级文件；本地临时目录不会再生成跟踪文件；`git status --ignored` 中不再出现大量临时产物。
- 风险：设计稿可能仍在用，移动前询问。

### T-A10 提交规范与钩子执行

- 对应问题：P2-6。
- 状态：已完成（2026-12-03，迭代 I-32）。
- 完成内容：`.githooks/commit-msg` 改为只校验提交头（Conventional Commits + 强制 scope），不再向提交消息注入中英双语块；新增 `test/scripts/check_commit_messages.dart` 复查最近 10 条提交并接入 CI；本仓库已执行 `git config core.hooksPath .githooks`；`AGENTS.md`、`CLAUDE.md` 与 `.kiro/steering/development_workflow.md` 补上双层校验说明。
- 验收：故意用不合规提交头提交会被钩子拒绝；合规提交头通过；最近 10 条提交全部符合规范。
- 风险：钩子只影响本地，CI 检查只在最近 10 条范围内。

### T-A11 架构边界守卫

- 对应问题：P1-1、P1-13。
- 状态：已完成（2026-12-03，迭代 I-07；I-42 增加第三类计数）。
- 完成内容：新增 `test/scripts/check_architecture_boundaries.dart` 与基线文件，统计“非 shell 功能模块 import `features/shell`”、“`lib/core` import `lib/features`”与“功能模块转发 `lib/core` 的 export”三类边数；基线分别为 158、148、0，只允许下调；脚本接入 CI 与本地 `unit` 门禁。
- 验收：正常时退出 0；基线临时下调时退出 1；在功能模块追加一条 `export 'package:onepanel_client/core/...'` 时 `feature_reexport_core` 由 0 变 1 并退出 1；`unit` 门禁通过。
- 风险：守卫只冻结存量，没有消除 158 与 148 条现有依赖；真正迁移需要改动大量 import，必须等工作区干净后再做。

## 阶段 B：收敛核心结构

### T-B01 Shell 共享设施上移

- 对应问题：P1-1。
- 前置：阶段 A 完成。
- 状态：可开始。
- 范围：把 `server_aware_page_scaffold.dart`、`current_server_controller.dart`、`shell_navigation.dart`、`shell_list_bottom_padding.dart` 从 `features/shell` 上移到 `lib/shared/` 或 `lib/core/` 的明确归属目录；更新 100 余处调用方；`features/shell` 只保留壳与组合。
- 验收：功能模块不再 import `features/shell` 的页面骨架与服务器控制器；shell 到功能的依赖保持单向；架构守卫增加反向依赖检查。
- 风险：移动会改大量 import，需要分批按目录提交；先移动最常用的两个文件，验证可行后再移动其余。

### T-B02 模块目录模板迁移

- 对应问题：P1-19。
- 状态：已完成（I-255 模板定义，I-256 与 I-257 完成 Provider 归位，I-258 至 I-261 完成设置模块页面迁移）。
- 完成内容：I-41 删除 `lib/pages`（设置页 3 个文件迁入 `lib/features/settings/`，2 个 13 行薄转发页因无调用方直接删除）与 `lib/ui/mobile`；新增 `test/scripts/check_directory_layout.dart` 规定 `lib/` 顶层 8 个允许目录，`lib/widgets` 列为待迁移项；I-237 将 `lib/widgets/navigation` 三个组件迁入 `lib/features/shell/widgets/navigation` 并删除根级目录；I-255 新增 `docs/development/module_layout_template.md`，定义标准四级目录、规模规则、依赖方向与现有例外；I-256 与 I-257 完成 AI 与设置模块 Provider 归位；I-258 至 I-261 完成设置模块 19 个页面迁入 `pages/`。
- 剩余范围：无（模板例外表中的 shell、monitoring、security、server 与 onboarding 按模板保留现状）。
- 验收：每个迁移后的模块目录结构一致；旧路径全部删除；测试 import 同步更新；`lib/` 顶层目录与守卫清单一致。
- 风险：纯目录搬迁没有价值，迁移时必须同时解决该模块的一个具体问题。

### T-B03 Repository 与 Service 职责统一

- 对应问题：P1-5。
- 前置：T-B01。
- 状态：待决策（容器与网站两个模块已收口，见 I-72、I-73；剩余 3 处按配置取客户端需先定规则）。
- 范围：选 3 个代表模块（`containers`、`settings`、`website_ssl`）先定职责：Repository 负责取数、解析、缓存、错误映射；Service 负责业务编排。禁止 Service 直接 `ApiClientManager.instance`，禁止 Widget 直接 `PanelSession`。对只做转发的仓库，合并进 Service 或补齐真实能力。
- 交付（I-72）：`ContainerRepository` 接管 Compose 项目分页查询与容器日志流，`ContainerService` 不再直接取客户端；仓库负责 Compose 客户端的缓存与服务器切换时的清理。
- 交付（I-73）：`WebsiteAccountService` 与 `WebsiteTemplateService` 改为注入 `WebsiteRepository`，共用公开的 `ensureWebsiteApi()`，不再各自缓存客户端。
- 剩余：`settings` 与 `file_transfer` 三处直接取客户端属于「按用户填写的配置取客户端」，与仓库持有的当前服务器客户端属于两种语义，需要先定规则再迁移。
- 验收：3 个模块内不存在绕过仓库的 API 获取；仓库有明确职责说明；测试可以只替换仓库。
- 风险：不同模块现状差异大，先定规则再迁移，避免一刀切。

### T-B04 DPanel 页面收进 Provider 与 Service

- 对应问题：P1-5、P1-9。
- 前置：T-B03。
- 状态：依赖中（等待 T-B03）。
- 范围：`dpanel_module_sections.dart` 的直接 `PanelSession` 调用迁入 Provider/Service；`_safeLoad` 的静默兜底改为显式错误状态；能力矩阵建立单一声明。
- 验收：DPanel 页面不再直接调用会话；失败时界面显示错误态，不应显示空列表；能力判断只有一个入口。
- 风险：DPanel 会话结构特殊，可能需要先补一层适配 Service。

### T-B05 信封解包收口

- 对应问题：P1-7。
- 状态：已完成（I-242 至 I-245 分批归口，手工解信封存量清零，基线为空）。
- 前置：T-A01（工作区已有部分迁移）。
- 范围：以 `ApiEnvelope` 与 `ApiResponseParser` 为唯一入口；删除 170 处私有 `_unwrap` / `_extract`；处理 48 处根映射回退与 96 处直接 `as Map`；`ai_v2`、`panel_session_client`、`dpanel_adapter` 的独立逻辑改为复用。
- 验收：`lib/api/v2` 中私有解包为 0；四种信封场景（正常、空数据、根映射、HTML 回退）有接口约定测试；解析失败抛出明确异常。
- 风险：部分端点确实返回根映射，需保留白名单并记录原因，白名单放在一个文件。

### T-B06 模型单一来源（试点）

- 对应问题：P1-6。
- 前置：T-B05。
- 状态：可开始（同名类型已于 I-223、I-224 清零，试点模块合并待推进）。
- 范围：选一个重复最集中的模块（建议设置或容器），把重复类合并为一份；API 客户端内的模型定义迁到 `data/models`；调用方统一 import。
- 验收：该模块无跨文件重名类；JSON 字段与上游 swagger 对照有测试；旧类删除。
- 风险：合并字段时需要确认上游是否真的同义，不能因为名字相同就合并。

### T-B07 模型序列化统一

- 对应问题：P1-6、P2-2。
- 前置：T-B06。
- 状态：依赖中（等待 T-B06）。
- 范围：先定策略（建议以 `json_serializable` 为主），把一个中等模块的 10 到 20 个模型迁移为生成式；为集合字段统一默认值，避免服务端 `null` 导致崩溃；保留手写解析的例外清单。
- 验收：该模块模型全部使用同一方式；`build_runner` 产物与源文件一致；空值回归测试通过。
- 风险：生成式模型会改变部分字段的 `fromJson` 行为，需要逐字段对照。

### T-B08 超大 Provider 分离

- 对应问题：P1-4。
- 前置：T-B03。
- 状态：依赖中（等待 T-B03）。
- 范围：按业务域划分 `ContainersProvider`、`MonitoringProvider`、`PanelAccountSecurityProvider`。先分离容器（容器/镜像/仓库/模板/daemon），再分离监控（数据抓取/历史缓存/页面可见性），最后分离安全（登录/MFA/Passkey/会话）。
- 验收：每个状态对象不超过两个业务域；原 Provider 的公开方法有迁移映射；页面行为不变；单元测试可按域独立运行。
- 风险：页面改动面大，需要先建立行为基线测试。

### T-B09 模块清单单一来源

- 对应问题：P1-10。
- 前置：T-B01、T-B02。
- 状态：依赖中（等待 T-B01）。
- 范围：定义模块清单文件（标识、标签、图标、强调色、主路由、是否可固定、是否需要服务器、面板支持、原生入口标识）；Dart 侧从清单读取或生成 `ClientModule` 元数据；增加一致性守卫，检查枚举、路由、注册表、面板分区是否齐全。
- 验收：新增一个测试模块时，守卫能列出缺失的登记点；删除一个模块时，守卫能发现残留引用；四套原生入口使用同一标识。
- 风险：生成代码会影响现有 import，需要保留稳定的公开类型。

### T-B10 桌面壳与平板分支合并

- 对应问题：P1-2。
- 前置：T-A06。
- 状态：可开始。
- 范围：把 macOS 与 Windows 的 shell 内容页抽成公共基类或共享 Widget，只保留平台差异；合并 `AppShellPage` 中平板的两条渲染分支；确认 `ui/mobile` 空目录是否保留。
- 验收：同一交互只有一处实现；两平台差异集中在明确的平台适配文件；平板导航测试覆盖两条宽度区间。
- 风险：macOS 标题栏与 Windows 宿主行为不同，抽象时保留可覆盖点。

### T-B11 页面与 Provider 作用域统一

- 对应问题：P1-3。
- 前置：T-B09。
- 状态：依赖中（等待 T-B09）。
- 范围：路由表不再创建模块级 Provider；页面构造统一走 `ModuleRegistry`；为 `WebsiteTemplateProvider`、`GroupCenterProvider`、`SystemLogsProvider` 等多入口实例建立单一作用域。
- 验收：同一页面从路由与壳入口进入，状态一致；重复创建点清零；相关测试覆盖“进入、返回、再次进入”。
- 风险：作用域提升可能让页面之间共享超出预期的状态，需要逐页确认。

### T-B12 超时与重试策略表

- 对应问题：P1-8。
- 状态：已完成（I-254 完成最后 6 处端点级覆盖迁移；`update_v2` 已删除）。
- 完成内容：新增 `lib/core/network/api_timeout_policy.dart` 与 `docs/development/api_timeout_policy.md`，按等待原因给出 11 组命名常量；默认超时从 `ApiConstants` 的三个整数常量迁移为 `Duration` 常量并删除旧常量；`dio_client`、`panel_http_client`、`onepanel_websocket_connector`、`process_ws_client`、`vm_v2`、`toolbox_v2`、`xpack_model_downloader_v2`、`container_log_stream_v2`、`native_channel_read_operations`、`app_update_service`、`github_release_api` 与 `dio_client_test` 共 15 处改为引用常量，数值不变。
- 重试核对：`retry_interceptor` 已限定只有无请求体的 `GET`/`HEAD`、非流式、单次重试、尊重 `Retry-After`；写操作默认不重试，需要时用 `disableRetryKey` 显式关闭。
- 验收：新增端点不再各自写超时；例外集中可查；重试行为有测试覆盖。
- 风险：放宽或收紧超时会影响真实面板体验，需要真机验证。

### T-B13 平台能力 facade 补齐或删除

- 对应问题：P1-9。
- 前置：无。
- 状态：待决策（`PlatformMediaService` 与 `PlatformDownloadService` 已清理，其余非 HarmonyOS 下载能力去留待决定）。
- 范围：`PlatformFileService` 与下载能力的实现逐个核对实现与调用方；补齐非 HarmonyOS 实现，或删除没有真实调用方的接口；MDUI3 下载在 iOS、macOS、Windows、Linux 至少可用。
- 验收：每个 facade 方法要么有真实实现，要么不存在；界面不再靠捕获 `UnsupportedError` 判断能力。
- 风险：平台文件保存涉及权限，需要按平台验证。
- 进展（I-56、I-61）：`PlatformMediaService` 无任何调用方且唯一方法恒返回 `false`，已删除。`PlatformDownloadService` 抽象接口与 `UnsupportedPlatformDownloadService` 在 I-61 删除：只有一个真实实现（`OhosDownloadService`），调用方 `TransferManagerProvider` 本来就直接注入具体类型，接口没有承担任何判断。任务数据定义保留为 `platform_download_task.dart`。

### T-B14 原生桥接层反向依赖与写通道分文件

- 对应问题：P1-13。
- 前置：T-B03。
- 状态：依赖中（等待 T-B03）。
- 范围：`native_channel_write_handlers.dart` 按业务域分成多个文件；桥接层只调用 facade 或 Repository 接口；保留通道名与返回结构；增加“core 不得 import features”的守卫，先建立豁免清单再逐步清零。
- 验收：写通道单文件低于 800 行；core 反向依赖数量下降到豁免清单内；原生轨道不需要同步改动。
- 风险：大文件分文件容易产生遗漏，先用脚本统计每个 handler 的归属再移动。

### T-B15 容器与编排归属

- 对应问题：P1 中的模块双向依赖。
- 前置：待决策 D2。
- 状态：待决策（等待产品决策 D2）。
- 范围：如果合并，把 `orchestration` 的页面与 Provider 并入 `containers`，保留路由兼容；如果不合并，把共享对话框与 Provider 上移到 `shared`，消除双向 import。
- 验收：两个模块之间没有双向 import；路由与原生入口行为保持。
- 风险：涉及产品入口与用户习惯，先决策再动。

### T-B16 平台能力与界面提示的对应说明

- 对应问题：P1-9。
- 前置：无。
- 状态：已完成（I-64）。
- 范围：把 `PlatformCapabilities` 里每个能力开关与界面上的提示或隐藏行为写成一份对照表，说明哪些能力当前不可用、界面如何表达；覆盖下载、媒体预览、Passkey、系统文件选择、日志导出。
- 交付：新增 `docs/development/platform_capability_matrix.md`，列出 9 个开关的判定条件、生产调用方与界面行为；删除 `supportsSecureStorage`、`supportsNativeLogExport`、`supportsNativeMediaPreview`、`supportsPasskeys` 四个零调用方开关；新增 `test/scripts/check_platform_capability_consumers.dart`，要求每个开关都有调用方且登记在表里；`lib/main.dart` 的桌面判定从本地的 `Platform.isMacOS` 组合改为调用能力对象。
- 验收：每个能力开关在文档里有对应界面行为；新增能力时必须同时登记表格。
- 风险：文档与行为的对应需要逐页核对，容易遗漏隐藏入口。

## 阶段 C：建立防回归与体验基线

### T-C01 严格静态检查

- 对应问题：P0-2、P1-19。
- 状态：可开始（core、shared、test/api_client、data/repositories、data/panels、test/scripts 已启用 strict-casts 并清零；data/models 与 features 待推进）。
- 完成内容：新增 `lib/core/`、`lib/shared/`、`lib/data/repositories/`、`lib/data/panels/`、`test/api_client/`、`test/scripts/` 六处 `analysis_options.yaml`，启用 `strict-casts`；共修正 24 处类型转换错误，当前 `flutter analyze --no-pub` 为 0 issue。
- 存量测量：根层启用 strict-casts 时共有 174 个错误，其中 `lib/features` 121 个、`lib/data` 29 个、`test/api_client` 16 个、`lib/shared` 4 个、`lib/core` 4 个；core、shared、test/api_client 与 data 的非模型子目录已在 I-21、I-22、I-23、I-31 清零。
- 剩余范围：`lib/data/models` 的 29 个错误集中在 `ai_models.dart`（28 个）与 `common_models.dart`（1 个），两个文件都处于在途修改；`lib/features` 121 个需等干净工作区。
- 验收：新增代码无法引入裸 `dynamic` 与宽泛捕获；存量按目录逐步清零。
- 风险：严格规则会产生大量告警，需要按目录分批推进；`lib/features` 存量最大，必须先有干净工作区。

### T-C02 设计令牌与间距守卫

- 对应问题：P2-2、P2-4。
- 前置：T-C01。
- 状态：依赖中（等待 T-C01）。
- 范围：把页面中的固定颜色、字号、间距、圆角纳入守卫；为间距与圆角补语义令牌；保留合理的例外清单。
- 验收：新增页面不能直接写 `Color(0xFF...)` 或魔法数字间距；例外有记录。
- 风险：令牌过多会制造新抽象，只为高频语义建令牌。

### T-C03 Golden 与 UI 测试扩展

- 对应问题：P1-17。
- 前置：T-A05。
- 状态：可开始。
- 范围：为关键页面（登录、仪表盘、容器列表、文件列表、设置、网站详情）补中英双语与浅色/深色 golden；CI 运行 golden 测试。
- 验收：关键视觉变化会在 CI 中体现；golden 失败有可读的差异产物。
- 风险：golden 对字体与平台敏感，需要固定测试环境。

### T-C04 无障碍基线

- 对应问题：P2-4。
- 前置：无。
- 状态：可开始。
- 范围：按 `flutter-a11y-audit` 的检查项，先做 10 个高频页面：语义标签、48×48 触控目标、对比度与焦点指示器；补相应 widget 测试。
- 验收：10 个页面通过检查；新增页面评审清单包含三项检查。
- 风险：原生轨道的无障碍需要各自平台的测试工具。

### T-C05 性能基线

- 对应问题：P2-4。
- 前置：T-C03。
- 状态：依赖中（等待 T-C03）。
- 范围：记录冷启动耗时、首屏渲染耗时、页面切换耗时、长列表滚动帧率；建立阈值与回归对比方式。
- 验收：每次发布前有性能报告；明显回退能被发现。
- 风险：不同机器差异大，需要固定测试设备或归一化。

### T-C06 原生轨道视图数据约定

- 对应问题：P1-13、P1-9。
- 前置：T-B14。
- 状态：依赖中（等待 T-B14）。
- 范围：为原生轨道定义“视图数据”结构，通道返回界面直接可用的数据，不返回业务实体与内部实现；每条轨道建立功能覆盖清单。
- 验收：原生页面不再通过多个通道拼装业务逻辑；覆盖清单能看出哪些能力缺失。
- 风险：会改变部分通道返回结构，需要原生侧同步。

### T-C07 凭据加密

- 对应问题：P1-14。
- 前置：待决策 D6。
- 状态：待决策（等待决策 D6）。
- 范围：macOS 回到 Keychain 或对凭据文件加密；HarmonyOS 接系统加密存储；迁移旧数据并在失败时保留原数据。
- 验收：凭据不以明文写入文件；迁移有回退与错误提示；相关测试覆盖损坏文件与解密失败。
- 风险：会影响已有安装的登录状态，需要兼容迁移。

### T-C08 崩溃上报与日志集中

- 对应问题：P1-15。
- 状态：可开始（空捕获、IP 脱敏、URL 脱敏、日志包名与 Web 日志持久化已完成；崩溃上报待做）。
- 完成内容：新增 `test/scripts/check_empty_catches.dart` 与 `test/scripts/empty_catch_baseline.txt`，禁止新增空捕获，接入 CI 与 `unit` 门禁；4 个文件里 7 处空捕获补上带包名日志，存量 10 → 3。新增 `lib/core/services/logger/log_sanitizer.dart`，把脱敏从私有实现提取为可测模块：公网 IPv6 与 IPv4 一并掩码，内网、回环、链路本地、唯一本地与组播保留；URL 的账号密码与查询参数值遮蔽，主机与路径保留。累计新增 15 项单元测试。新增 `test/scripts/check_log_packages.dart` 与 `test/scripts/log_package_baseline.txt`，禁止新增不带包名的日志调用；13 个文件共 275 处 `appLogger.d/i/w/e/t/f` 改为 `xWithPackage`，存量 275 → 0。新增 `lib/core/services/logger/web_log_buffer.dart` 与 `web_log_store.dart`，Web 日志按行数与字符数双重上限缓冲并节流写入 IndexedDB，刷新后从持久化恢复，新增 10 项单元测试。
- 剩余范围：接入可脱敏的崩溃上报。
- 验收：线上异常有可定位记录；日志中不出现密钥、完整 IP、查询参数；每条日志都能按模块过滤；浏览器刷新后日志不丢。
- 风险：隐私政策与合规需要同步更新；剩余 3 处空捕获在 `app_icon.dart`，受在途修改阻塞；Web 日志写入 IndexedDB 后占用浏览器配额，已用行数与字符数上限约束。

### T-C09 Web 与 HarmonyOS CI

- 对应问题：P1-18。
- 前置：T-A03。
- 状态：可开始。
- 范围：增加 `flutter test --platform chrome test/web/`、`pnpm build:web`、`pnpm check:web`；增加 `hflutter build hap --release`；工作流 paths 包含自身文件。
- 验收：Web 与 HAP 构建在 PR 阶段可验证；失败阻断合并。
- 风险：HarmonyOS 构建环境依赖 DevEco 与 Flutter-OH，CI 配置成本较高。

### T-C10 仓库瘦身与技能分发

- 对应问题：P1-16。
- 前置：待决策 D10。
- 状态：待决策（等待决策 D10）。
- 范围：评估 `.agents` 是否改为按需安装或独立仓库；清理根目录临时文件；设计稿归档；保留 OpenSource 子模块只读。
- 验收：克隆体积与文件数明显下降；技能升级不再产生大量项目 diff；只读镜像规则不变。
- 风险：Agent 技能的可发现性会变化，需要同步更新使用说明。

### T-C11 文档自动生成

- 对应问题：P1-11。
- 状态：可开始（关键数字与文档索引已自动化；API 覆盖清单与内容键校验待做）。
- 完成内容：新增 `test/scripts/check_doc_metrics.dart`，校验模型数 125、客户端 39、功能模块 33、API 路径 870、调用 1,029；新增 `test/scripts/generate_doc_index.dart`，从目录结构生成 `docs/development/index.md`（现行文档、模块文档聚合、归档统计），`--check` 模式在索引过期时退出 1。两者都接入 CI 架构守卫与 `unit` 门禁。
- 剩余范围：API 覆盖清单与模型清单的生成；文档同步检查改为内容键校验。
- 验收：数字类声明无法手写漂移；文档索引自动更新；CI 能阻止过期数字与过期索引。
- 风险：当前守卫使用固定期望值，代码统计变化时需要同步修改脚本与文档；索引生成器依赖文档目录结构，新增分类时需要调整脚本。

### T-C12 模块与端点清单核对

- 对应问题：P1-10、P1-11。
- 前置：T-B09。
- 状态：依赖中（等待 T-B09）。
- 范围：用脚本从代码生成模块清单与端点清单，与上游 `swagger.json` 对照；把缺口与客户端增强分别列出。
- 验收：模块数、端点数、缺口数有可重复输出；README 与台账引用同一份结果。
- 风险：不同统计口径需要先统一，避免再次出现 425 与 861 并存。

### T-C13 统一「API 模块」与「功能模块」两种口径

- 对应问题：P1-11。
- 前置：无。
- 状态：已完成（I-63）。README、README.zh、CLAUDE 里指 API 模块的措辞统一加「V2 API」限定，指目录数量的措辞写明「功能模块目录」；`architecture_map.md` 的模块地图开头增加两种口径的定义表。
- 验收：文档里单独出现「34 个模块」时读者能判断指哪一类；`check_doc_metrics.dart` 只校验目录数量这一个口径。
- 风险：措辞改动会碰到 README 与 CLAUDE 的多处行，需要重新跑文档数字检查。

### T-C14 三条未接线原生通道的处理

- 对应问题：P1-9、P1-15。
- 状态：已完成（I-248 三条通道分别接线：Windows 窗口置顶、macOS 原生标题、macOS 外观上下文；允许清单已移除通道文件）。
- 范围：`onepanel/windows_bridge`、`onepanel/macos_shell`、`onepanel/macos_appearance` 三条通道的原生侧已有处理器，Dart 侧类没有任何引用。二选一：接线到界面，或两侧一起删除并把能力缺口写进台账。
- 验收：每条通道只有「已接线且有调用方」或「两侧都不存在」两种状态，不再存在单侧实现。
- 风险：删除要同时改 `windows/runner` 与 `macos/Runner` 的原生代码，需要跑 Windows 与 Apple 构建门禁。

### T-B17 网站模块剩余重复的收口

- 对应问题：P1-2。
- 前置：`website_config_center_page.dart` 的在途改动提交。
- 状态：可开始。
- 范围：`WebsiteConfigPage` 有 4 处相同的路由构造（2 处在 `website_config_center_page.dart`、1 处 `website_routing_rules_page.dart`、1 处 `website_security_access_page.dart`），在页面类上增加静态 `open` 方法后统一调用；`updateHttpsConfig` 在两个 service 里的重复实现与 `_channelLabel` 的两份映射一并处理。
- 验收：`WebsiteConfigPage` 的路由构造只剩页面类里的一个方法；相关重复函数从扫描报告中消失。
- 风险：路由构造改动会影响页面跳转，需要跑 UI 门禁与网站模块测试。

### T-B18 重复函数扫描接入门禁

- 对应问题：P1-2、P1-17。
- 前置：无。
- 状态：已完成（I-67）。
- 范围：把 `architecture-review-20261203/dup_funcs.py` 的判定逻辑整理成 `test/scripts/check_duplicate_functions.dart`，用允许清单登记框架结构（`initState`、`dispose`、`toJson`）与确有必要的成对实现，其余逐字符相同的函数直接失败。
- 交付：新增检查脚本与基线 `duplicate_function_baseline.txt`（14 组、42 处实现），框架固定方法按名字排除；新增 `docs/development/duplicate_function_inventory.md` 逐组写出出现位置与处理优先级；检查接入 CI 与 `unit` 门禁。
- 验收：新增的重复函数在提交前就会被拦下；清单条目在重复消失后提醒移除。
- 风险：判定只覆盖逐字符相同的函数体，语义相同但写法不同的重复仍需人工发现，门禁不能宣称覆盖全部重复。

### T-B19 门禁用例的发现范围

- 对应问题：P1-17。
- 前置：无。
- 状态：已完成（2026-12-06：`test_runner.dart` 的 `unit` 门禁已覆盖 `test/features/` 下全部非 `testWidgets(` / 非 `matchesGoldenFile(` 的纯 Dart 用例，消除 66 个漏跑文件）。
- 现象：`unit` 门禁只发现 `test/features/**/providers` 与 `test/features/**/services` 两个子目录的用例（`test/scripts/test_runner.dart` 的 `_discoverFeatureUnitDirs`），`test/features/<模块>/` 顶层的 provider、页面与策略用例都不执行。`test/features/databases/database_layout_policy_test.dart` 因为页面换成共享列表组件而失败（见 I-75、I-76），长期为红，没有任何门禁报出。
- 范围：二选一。把顶层用例并入 `unit`，会显著增加门禁时长；为顶层用例单独建一个 `features` 目标，需要同步 CI 与文档。两个方向都要在 `test_runner` 与 CI 里保持一致。
- 验收：`test/features` 下的用例都有门禁在执行，失败会在 CI 里报出；门禁时长与现有基线相比有记录。
- 风险：并入 `unit` 会让本地门禁从约 4 分钟涨到十几分钟；单独目标容易在 CI 里被漏挂。

### T-B20 策略用例的断言对象

- 对应问题：P1-17。
- 前置：T-B19。
- 状态：可开始。
- 范围：`database_layout_policy_test.dart` 这类用例通过读取源文件、断言文本片段来保护设计决定，重构一次就失效。逐个检查 `test/features` 下所有 `*_policy_test.dart`，把断言改成对渲染结果或对外行为的检查；无法改成行为断言的用例，明确写出它保护的设计决定并缩短断言范围。
- 验收：`test/features` 下的策略用例在页面实现变化后仍然有效，或者被替换成行为用例。
- 风险：部分设计决定只能通过源码文本表达（例如断点数值），改写时容易把检查变弱。

### T-B21 错误文案逐模块迁移

- 对应问题：P1-15。
- 前置：无。
- 状态：已完成（I-262 完成最后 5 处 AI 页面迁移，原始错误文本存量清零，门禁保留空基线）。
- 范围：把界面状态字段里的 `e.toString()` 换成 `ErrorMessageUtils.userFacingMessage(error)`。原始存量 45 处，I-262 后为 0。
- 交付（I-83 至 I-87）：文件 13 处、数据库 11 处、虚拟机 5 处、网站 6 处、设置 3 处、分组 2 处、容器 2 处、安全 1 处、工具箱 1 处全部改完；新增 `check_raw_error_strings.dart` 门禁与逐次下调的基线；清单 `error_presentation_inventory.md` 写明判定范围与迁移步骤。
- 验收：基线清零，门禁保留空基线；每个模块错误提示用例覆盖新文案。
- 风险：部分用例断言具体错误文本，迁移时需要同步调整；判定只看赋值形态，调用参数里的原始文本仍需人工阅读。

### T-B22 安全验证页用例的并行执行波动

- 对应问题：P1-17。
- 前置：无。
- 状态：已完成（I-89）。
- 现象：`test/features/security/security_verification_page_test.dart` 单独运行时 22 项全部通过；与 `test/features/settings` 或 `test/features/toolbox` 一起运行（默认并发）时有 1 项失败；加 `--concurrency=1` 后两者都通过。
- 根因（I-89）：失败点是登录提交之后的 `pumpAndSettle`。请求进行中界面上有一直在转的进度指示器，`pumpAndSettle` 要等所有动画停下，负载升高后前一步 80 毫秒的固定等待不够，请求没结束，于是等到超时。
- 交付（I-89）：新增 `pumpUntilText` 有界推进辅助函数，替换两处等待真实异步结果的 `pumpAndSettle`；`security` 与 `settings`、`toolbox` 以及五个目录并行运行全部通过（64、50、135 项）。
- 验收：该文件与任意其他模块用例并行运行时稳定通过。
- 剩余风险：该文件还有十余处 `pumpAndSettle`，其余测试文件同样存在这类写法，尚未统一排查。

### T-B23 覆盖率增加按变更文件统计的第二口径

- 对应问题：P1-17。
- 前置：无。
- 状态：已完成（2026-12-09 决策：不进提交门禁；`report_changed_coverage.dart` 保留为本地展示脚本，行覆盖率与覆盖完成度由接口端点覆盖与页面用例覆盖承担）。
- 现象：现有覆盖率只有一个比值：子集用例覆盖的行除以 `lib/` 全部逻辑行。功能代码一增长，比值就会被压低，I-91 实测从 9.9% 掉到 8.5%，下限被迫从 9.0 下调到 8.0。这个指标无法回答「本次改动有没有被用例覆盖」。
- 交付（I-95）：`test/scripts/report_changed_coverage.dart` 把 `lcov.info` 与变更文件求交后逐个打印覆盖率；实测 197 个变更文件里 70 个有覆盖、120 个零覆盖、7 个无数据。脚本不参与门禁。
- 范围：口径定下来之后，把展示脚本接成提交前检查；保留全仓比值作为长期趋势指标。
- 验收：提交前能看到本次改动文件的覆盖率；全仓比值不再承担保护职责。
- 风险：改动文件的覆盖率在重构期可能很低（移动代码、删除代码），需要一个合理的豁免规则，否则会频繁失败；覆盖率采集目前只覆盖单元子集，界面改动基本查不到。

### T-B24 大文件分文件治理（推荐阈值以上）

- 对应问题：P1-9（文件规模）。
- 前置：无。
- 状态：待决策（先定治理范围与顺序）。
- 现象（I-99 实测，`dart run test/scripts/report_large_files.dart`）：1080 个 Dart 文件里，超过 1500 行强制上限 1 个、界面文件超过 800 行推荐阈值 4 个、逻辑文件超过 500 行推荐阈值 51 个。
- 优先候选：

| 文件 | 非空非注释行 | 现状 |
| --- | --- | --- |
| `lib/core/channel/native_channel_write_handlers.dart` | 3959 | 强制上限的唯一豁免项，登记在 `check_flutter_ui_guards.dart` 的 `_legacyOversizedFiles` |
| `lib/config/app_route_entries.dart` | 1447 | 路由表，属于配置文件 |
| `lib/features/security/panel_account_security_provider.dart` | 892 | 状态层，业务逻辑集中 |
| `lib/features/websites/pages/website_ssl_accounts_actions_part.dart` | 859 | 界面动作 part |
| `lib/features/containers/containers_provider.dart` | 790 | 状态层 |
| `lib/features/settings/terminal_settings_page.dart` | 926 | 界面页（超过 800） |
| `lib/features/files/transfer_manager_page.dart` | 890 | 界面页（超过 800） |
| `lib/features/terminal/terminal_page.dart` | 870 | 界面页（超过 800） |
| `lib/features/apps/installed_app_detail_page.dart` | 868 | 界面页（超过 800） |

- 范围：按「先界面页、后状态层、最后原生通道」的顺序分批分文件；每批只处理一个文件，处理完当批门禁全绿再继续。
- 验收：推荐阈值以上的文件数量下降，`_legacyOversizedFiles` 豁免项清空。
- 风险：原生通道文件被大量原生侧调用方依赖，分文件时要保持通道方法名与参数不变；界面页分文件涉及布局，需要有页面用例兜底。

### T-B25 Provider 基类的推广范围

- 对应问题：P1-1（状态写法并存）、P1-2（平行实现）。
- 前置：无。
- 状态：待决策。
- 现象：仓库里并存三种状态写法：模块内基类（`OrchestrationProviderBase`、`ToolboxSnapshotProvider`）、`AsyncStateNotifier` 混入（运行时、SSH、网站）、各模块自建骨架（设置、数据库、AI、文件）。
- 候选：全部模块统一到 `AsyncStateNotifier` 加公共变更辅助；或保持模块内基类、新模块沿用它；或建全局基类。
- 影响：统一会触及数十个 Provider 与页面读取方式；保持现状则同类骨架仍有三种写法。记录见 `architecture_decisions.md` 的 AD-07。
- 验收：同一类状态写法在一个模块内只有一种；新模块新建 Provider 时不需要从旧模块复制骨架。
- 风险：全局基类会强迫语义不同的读取流程共用参数，属于为了形式统一而合并语义不同的概念。

### T-B26 桌面壳三套页面是否合并

- 对应问题：P1-2（平行实现）、P1-9（文件规模）。
- 前置：无。
- 状态：待决策。
- 现象：`lib/ui/desktop/common/app/desktop_shell_page.dart`（164 行）、`macos/app/macos_shell_content_page.dart`（184 行）、`windows/app/windows_shell_content_page.dart`（220 行）约八成重叠；差异包括顶栏跨侧栏与右侧两种布局、Windows 的嵌入路由横幅、macOS 的触屏浮动按钮与快捷键修饰键。
- 候选：合并成一套带平台样式参数的壳；或保持三套，只抽公共状态与构建片段。
- 影响：合并涉及产品可见的界面差异，需要逐平台核对；抽公共片段改动小但收益有限。记录见 `architecture_decisions.md` 的 AD-09。
- 验收：三套页面共享同一份模块切换与路由状态逻辑。
- 风险：合并后平台差异靠参数表达，参数会逐渐增多，反而降低可读性。

### T-B27 `container_v2` 与 `docker_v2` 的容器镜像端点重复

- 对应问题：P1-2（平行实现）、P1-5（模块边界）。
- 前置：无。
- 状态：已完成（`docker_v2` 已删除，镜像端点统一在 `container_v2`；I-250 按上游 `dto/image.go` 重写五组请求模型）。
- 现象：`lib/api/v2/docker_v2.dart` 有 15 个 `/containers` 端点，其中镜像相关 7 个（`image/all`、`image/pull`、`image/build`、`image/load`、`image/save`、`image/tag`、`image/push`、`image/search`）与 `lib/api/v2/container_v2.dart` 的 73 个端点重复；两边用同一批请求模型，因此请求体基线里同一缺陷被记了两次。
- 调用现状：编排模块的仓库层走 `DockerV2Api`，容器模块走 `ContainerV2Api`；两个客户端都有真实用途，删除任一侧都要改调用方。
- 候选：镜像端点归 `container_v2`，`docker_v2` 只保留真正独有的端点；或反之，把容器相关全部归 `docker_v2` 并让容器模块改用它。
- 影响：归属确定后，请求体基线里 5 条重复记录可以合并为一份，镜像相关修一次即可。
- 验收：同一端点只出现在一个客户端里；请求体基线里没有同端点两条记录。
- 风险：两侧调用方分布在多个模块，迁移期间容易遗漏；`docker_v2` 当前带在途改动，需等提交后再动。记录见 `architecture_decisions.md` 的 AD-12。

### T-B28 重复端点治理（79 个）

- 对应问题：P1-2（平行实现）、P1-5（模块边界）。
- 前置：无。
- 状态：已完成（I-109 至 I-119、I-212 至 I-221 已将跨客户端重复端点全部清零，`duplicate_endpoint_baseline.txt` 为空）。
- 现象：`dart run test/scripts/check_duplicate_endpoints.dart` 报告 79 个端点出现在两个及以上客户端里；清单与分类见 `duplicate_endpoint_inventory.md`。
- 范围与顺序：

| 批次 | 内容 | 预计减少 |
| --- | --- | --- |
| 1 | 删除 `user_v2`（旧认证实现），四个认证端点重复随之消失 | 5 |
| 2 | 确认 `/groups` 系列在系统分组与网站分组里是同路径不同语义，补注释后从基线移除 | 4 |
| 3 | 聚合型客户端（`setting_v2`、`logs_v2`、`file_v2`）收窄到本模块端点，调用方改走对应客户端 | 约 40 |
| 4 | 跨模块复用端点逐条判定保留或改归属（含 T-B27 的容器镜像） | 剩余 |

- 验收：基线清零或只剩已说明的跨模块复用项；每个保留的重复项在清单里有原因。
- 风险：第 3 批要改服务层与仓库层取客户端的方式，涉及较多调用方；`docker_v2`、`user_v2`、`file_v2`、`setting_v2` 等文件当前带在途改动，需要等提交后再动。

### T-B29 未接线的登录与安全流程

- 对应问题：P1-6（无用接口堆积）、P1-7（功能缺口）。
- 前置：无。
- 状态：待决策。
- 现象：I-118 删除认证客户端 5 个没有调用方的方法：欢迎页内容、API 密钥修订、密码过期重置、Passkey 登录两步。配套的 `PasskeyService.authenticateCredential` 也没有调用方。Passkey 注册与 MFA 管理已接线，登录与管理是两个流程，目前只做了后者。
- 候选：实现 Passkey 登录与密码过期重置界面并接线；或确认产品不做，保持删除状态。
- 验收：删掉的方法要么重新实现并有界面入口，要么在台账里标注「不做」。
- 风险：密码过期重置涉及登录失败后的强制流程，界面分支多，需要先定义产品行为。记录见 `architecture_decisions.md` 的 AD-14。

### T-B30 容器与主机工具里没有入口的功能端点

- 对应问题：P1-6（无用接口堆积）、P1-7（功能缺口）。
- 前置：无。
- 状态：待决策。
- 现象：I-119 删除容器客户端 8 个与主机工具客户端 2 个零引用方法。其中「容器日志下载」「模版批量创建」「主机 supervisor 配置文件读取」属于上游有、客户端没入口的功能；「卷删除」「镜像仓库状态与搜索」在编排模块里有同类实现；「容器信息读取」「资源限制」「Daemon 键值配置」「主机工具配置设置」没有界面。
- 候选：需要这些能力时重新实现并接线；或确认产品不做。
- 验收：每个端点要么有界面入口，要么在台账标注「不做」。
- 风险：容器日志下载与模版批量创建涉及文件写入与批量提交，需要先定义交互。记录见 `architecture_decisions.md` 的 AD-15。

### T-B31 原生通道分层治理（已完成，门禁基线清零）

- 对应问题：P1-4（跨层访问）、P1-2（平行实现）。
- 前置：无。
- 状态：已完成。I-120 至 I-127、I-236、I-252、I-253 累计迁移 29 处；2026-12-14 迁移最后 2 处，`check_channel_direct_api` 存量归零。
- 现象：`test/scripts/check_channel_direct_api.dart` 曾报告 `lib/core/channel` 下 1 个文件 2 处直接取 API 客户端，现已为 0 处。

| 文件 | 处数 | 处理 |
| --- | --- | --- |
| `native_channel_database_deep_handlers.dart` | 2 | 删除 `databaseApiFactory` 与 `backupApiFactory` 两个测试注入口及对应工厂函数，23 个 handler 改为调用仓库方法；`DatabaseRepository` 新增 18 个方法，备份分页读复用既有 `BackupRepository.searchRecords` |

- 处理方式：按模块逐批把通道里的直接取用换成服务或仓库方法；仓库缺少对应方法时先在仓库补方法。已完成批次：I-120 数据库删除与网站重定向、I-121 至 I-123 容器与设置写通道、I-124 网站读通道、I-125 网站写通道、I-126 数据库远程配置与计划任务详情、I-127 文件移动与进程停止与容器仓库模版、I-236 Wget 下载改用文件传输服务、I-252 镜像推送改用容器服务与仓库、I-253 防火墙写操作改用防火墙服务与仓库、最后一批数据库深度读通道。
- 验收：基线文件数据行已删除；`check_channel_direct_api` 报告 0 处；通道用例 350 例通过，用例数与迁移前一致。
- 风险：测试替换点从「注入 API 桩」改为「注入仓库替身」，两个旧注入口已删除。后续通道测试需要按仓库接口造替身。

### T-B32 编排模版批量导入界面（跨服务器）

- 对应问题：端点 `/containers/template/batch` 已有客户端与仓库方法，缺界面入口。
- 前置：无。
- 状态：可开始（I-145 登记）。
- 现象：上游前端 `views/container/template/import` 的用法是先选目标面板、再勾选远端模版列表、最后批量创建到当前面板。本仓多服务器模型已经具备，缺的是「远端模版列表选择」这一层界面与会话切换配合。
- 处理方式：在编排模版页加入「从其他服务器导入」入口，先选服务器、再勾选远端模版，确认后按当前服务器调用 `batchCreateTemplates`；远端读取走 `searchComposeTemplate`，不新增端点。
- 验收：导入流程可用；`check_flutter_ui_guards` 通过；至少一条 widget 用例覆盖「未选择服务器时的空态」与「选择后确认导入」。
- 风险：跨服务器读取需要在界面里临时切换 API 客户端上下文，切换期间不得影响当前页其他请求；实现前先确认 `ApiClientManager` 的会话切换方式。

### T-B33 API 接口配置与密码到期重置的界面入口

- 对应问题：`/core/auth/api/update` 与 `/core/auth/expired/reset` 已在会话传输实现，缺界面入口。
- 前置：无。
- 状态：可开始（I-146 登记）。
- 现象：账号安全设置页目前只有生成 API 密钥与通行密钥管理；密码到期后的重置流程在登录阶段没有接续界面。
- 处理方式：在账号安全设置页加「API 接口配置」表单（提交 `updateApiConfig`）；在登录阶段识别密码到期状态，弹出重置表单并提交 `resetExpiredPassword`，成功后回到登录。
- 验收：两个入口可用；`check_flutter_ui_guards` 通过；至少一条 widget 用例覆盖提交成功与失败提示。
- 风险：密码到期状态需要先确认登录返回里哪个字段表示到期；实现前用真实面板或前端调用链路核对。

### T-B34 批量设置 HTTPS 入口

- 对应问题：`/websites/batch/ssl` 没有客户端与界面。
- 前置：无。
- 状态：已完成（I-148 登记，I-152 完成；同批的 `/websites/rewrite/custom` 在 I-149、`/websites/crosssite` 在 I-150、`/websites/exec/composer` 在 I-151 完成）。
- 交付：模型 `WebsiteBatchHttps`、客户端 `batchSetHttps`、仓库与状态层方法、网站列表批量操作里的「设置 HTTPS」入口；表单含启用开关、证书选择与 HTTP 配置模式。
- 验收：`flutter analyze` 通过；状态层用例覆盖证书编号与模式透传；`check_flutter_ui_guards` 通过。
- 残留：协议列表、加密算法与 HSTS 子域开关沿用默认值，界面没有给出编辑入口；批量任务日志没有接任务面板。
- 风险：证书列表取全部证书的第一页，证书很多时需要加分页或搜索。

### T-B36 网站分组迁移的产品确认

- 对应问题：`/websites/group/change`（上游 `dto.UpdateGroup`，参数为 `group` 与 `newGroup`）在接口定义里存在，本仓没有客户端。
- 前置：产品确认分组改名流程。
- 状态：待决策（I-151 登记，待产品确认）。
- 现象：I-151 核对上游前端全部源码后确认没有任何调用方；`terminal.groupChange` 属于终端命令模块的文案，与本路径无关。
- 处理方式：产品确认是否保留分组改名能力；确认要做时在分组管理页加入改名入口，并补客户端、仓库、服务与用例。
- 验收：有调用方或明确删除结论；不得为了覆盖率新建没有界面的客户端方法。
- 风险：分组改名会影响站点的分组归属，需要先确认服务端对空分组与重名的处理。

### T-B37 页面与端点覆盖脚本接入阻断

- 对应问题：两个覆盖脚本目前只输出报告；Dart 页面缺口已在 I-161 归零，具备接入阻断的条件。
- 前置：端点脚本需要先支持「按确定做法不建客户端」的排除清单，否则 `/websites/group/change` 与 `/vms/console/ws` 会一直报缺口。
- 状态：已完成（I-161 登记，I-162 完成）。
- 交付：页面脚本 `--strict` 只评估 Dart，原生改用 `--strict-native`；端点脚本引入 `test/scripts/api_coverage_exclusions.txt`，两条确定不建客户端的路径带理由登记；两个 strict 命令接入 `test_runner unit` 与 `flutter-ci.yml`。
- 验收：`report_api_coverage.dart --strict` 退出 0；`report_page_coverage.dart --strict` 退出 0；`test_runner unit` 退出 0；`guard_reference.md` 与 ROI 指标表同步更新。
- 残留：原生页面缺口 160 个，暂不阻断；排除清单新增条目必须写理由。

### T-B35 通知渠道分页列表与告警配置搜索

- 对应问题：`/alert/config/search` 没有客户端方法，通知渠道只在告警规则表单里作为选项读取。
- 前置：无。
- 状态：已完成（I-148 登记，I-153 完成）。
- 交付：客户端 `searchAlertConfigs`、服务 `searchConfigs`、状态层 `loadChannelPage`（分页追加）；通知渠道分区改为分页列表并带「加载」按钮，规则表单仍用渠道全量列表。
- 验收：`flutter analyze` 通过；状态层用例覆盖分页追加；`check_flutter_ui_guards` 通过；接口缺口从 3 条降到 2 条，剩余两条都是按确定做法不建客户端。
- 残留：渠道分页只支持顺序翻页，没有关键字过滤（接口定义里没有关键字字段）；渠道增删改沿用原有表单，没有单独的渠道管理页。
- 风险：渠道数量增长后需要确认是否需要关键字检索，若接口没有该字段则只能在前端过滤。

## 任务依赖图

```mermaid
flowchart TD
  A01[A01 分组提交] --> A02[A02 CI analyze]
  A01 --> A06[A06 删除无用代码]
  A02 --> A03[A03 守卫入 CI]
  A03 --> C01[C01 严格检查]
  A03 --> C09[C09 Web/HAP CI]
  A04[A04 测试诚实化] --> A05[A05 覆盖率]
  A05 --> C03[C03 Golden 扩展]
  A07[A07 文档归档] --> A08[A08 数字修正]
  A08 --> C11[C11 文档生成]
  B01[B01 Shell 解耦] --> B02[B02 模块模板]
  B02 --> B09[B09 模块清单]
  B03[B03 仓库职责] --> B04[B04 DPanel 收口]
  B03 --> B08[B08 分离超大 Provider]
  B05[B05 信封收口] --> B06[B06 模型试点]
  B06 --> B07[B07 序列化统一]
  B09 --> B11[B11 作用域统一]
  B14[B14 桥接分文件] --> C06[C06 原生视图约定]
```

## 建议领取顺序

第一批（可立即开始）：T-A01、T-A04、T-A06、T-A07。

第二批：T-A02、T-A03、T-A05、T-A08、T-A09、T-A10。

第三批：T-B01、T-B03、T-B05、T-B13。

第四批：T-B02、T-B04、T-B06、T-B08、T-B10、T-B11、T-B12。

第五批：T-B07、T-B09、T-B14；T-B15 等待 D2。

第六批：阶段 C 任务按决策结果领取。

## 待决策任务

以下任务在对应决策完成前不领取：

| 任务 | 依赖决策 |
| --- | --- |
| T-B15 容器与编排归属 | D2 |
| T-C07 凭据加密 | D6 |
| T-C08 崩溃上报 | D7 |
| T-C09 Web 与 HarmonyOS CI | D8 |
| T-C10 仓库瘦身 | D10 |
| T-B07 序列化统一 | D4 |
| T-A02 存量告警处理方式 | D5 |
| 原生轨道覆盖范围相关任务 | D1 |

### T-B38 iOS 与 macOS 测试目标无法编译

- 对应问题：`xcodebuild build-for-testing` 报 `Unable to resolve module dependency: 'Runner'`，RunnerTests 目标无法编译，原生用例（含 I-163 的 iOS 页面清单用例）在本机无法运行。
- 前置：无。
- 状态：已完成（I-163 登记，I-164 完成）。
- 根因：`-destination 'generic/platform=iOS Simulator'` 在 Xcode 27 上无法解析宿主模块；换成具体模拟器后测试目标正常编译。macOS 侧测试目标还需要先生成 `macos/Flutter/ephemeral` 文件。
- 交付：新增 `test/scripts/run_ios_native_tests.sh`，从 `simctl` 动态选第一台可用 iPhone，不写死机型；iOS 工作流增加页面清单用例步骤并把脚本加入 `paths`；macOS 命令写进页面覆盖清单。
- 验收：`ModulePageInventoryTests` 实际运行并 `TEST SUCCEEDED`；macOS `build-for-testing` 成功。
- 残留：macOS 尚未接入测试步骤；Windows 与鸿蒙仍受本机环境限制无法执行。

### T-B39 Windows 原生用例等待首次 CI 通过记录

- 对应问题：I-166 新增的 Windows 页面清单用例只能在 Windows 运行，本机没有 dotnet 与 Windows 运行时，尚无用例通过记录。
- 前置：`windows-native-build.yml` 在 `windows-latest` 上执行 `dotnet test`。
- 状态：已完成（I-248 在 `architecture-governance-20261203` 分支手动触发 Windows 工作流，run 47619420846 的 Native Host 构建、页面清单用例与步骤全部通过）。
- 现象：本机无法编译 `net8.0-windows10.0.19041.0` 目标；页面覆盖脚本按类型名匹配已记为覆盖。
- 处理方式：首次推送后查看 Windows 工作流结果；失败时按报错修 C# 用例或项目引用，不降级为注释式登记。
- 验收：Windows 工作流的 `dotnet test` 步骤通过，并把结果日期写进页面覆盖清单。
- 风险：Windows 工作流只在 `dev-v2` 分支触发，验证时机取决于合并节奏。

### T-B40 鸿蒙 ohosTest 缺少可执行验证环境

- 对应问题：I-167 新增的 `PageInventory.test.ets` 需要 Flutter-OH 与 DevEco 环境执行 `ohosTest`，本机没有这两套工具，CI 也没有鸿蒙工作流。
- 前置：安装 Flutter-OH 与 DevEco Studio，配置 `DEVECO_SDK_HOME`，或新增鸿蒙 CI 工作流。
- 状态：依赖中（I-249 已用本机 Flutter-OH 与 DevEco 26.0.0 完成 `hflutter build hap --release`，`ohosTest` 依赖可执行验证环境）。
- 现象：页面清单用例已登记在 `List.test.ets`，本机只能验证清单与目录一致，无法执行 ArkTS 用例。
- 处理方式：按 `docs/development/harmonyos_build_and_sideload.md` 准备环境后执行 `hvigorw test`；或在 CI 增加鸿蒙测试步骤。
- 验收：`ohosTest` 至少运行一次并输出通过记录，结果日期写进页面覆盖清单。
- 风险：鸿蒙工具链版本与 Flutter-OH 必须匹配 3.44.9+ohos-1.0.0，环境准备耗时较长。

### T-B41 客户端端点审计清单

- 对应问题：缺少逐文件的端点归属审计材料。
- 状态：已完成（I-169 完成）。
- 交付：`report_api_coverage.dart --per-client` 输出每个客户端的路径数与调用处数；`docs/development/swagger_client_audit_checklist.md` 给出 37 个客户端规模表与五项审计要点。
- 验收：`--per-client` 输出与覆盖清单口径一致；文档索引检查通过。
- 残留：审计要点依靠人工核对，后续可以挑两三个客户端做抽查，把结论回写到清单。

### T-B42 设置模块十二个端点的界面入口补齐

- 对应问题：`setting_v2` 里 12 个方法没有调用方，端点只服务设置模块，路径在客户端其他地方没有第二处定义，界面入口缺失。
- 前置：确认 `getSettingByKey` 是否保留（界面走全量读取，单键读取可能是历史遗留）。
- 状态：已完成（I-170 登记，I-171 至 I-174 完成 8 项界面接入，I-175 删除 2 个无消费方法，I-176 完成 SSH 连接检查，I-177 删除重复的全量设置读取）。
- 交付：面板设置页三个分区（面板访问、文件历史版本、文件 AI 助手），终端设置页两个分区（终端 AI 助手、本地连接检查），删除单键读取、描述保存与重复全量读取三个客户端方法；`/settings/description/save` 与 `/settings/search` 进排除清单并写明理由。
- 验收：`setting_v2` 的无调用方方法清零；`report_api_coverage --strict` 退出 0；`test_runner unit` 退出 0。
- 残留：描述保存端点没有客户端方法，等产品确认用途后再补。
- 范围：端口设置保存、面板绑定地址保存、全量设置读取、面板描述保存、历史版本设置读取与保存、文件 AI 设置读取与保存、终端 AI 设置读取与保存、SSH 连接检查。
- 交付：状态层方法、设置页入口、必要的本地化文案与用例；`getSettingByKey` 按产品结论保留界面或删除。
- 验收：`report_api_coverage.dart` 的无调用方列表里 `setting_v2` 条目清零；接口覆盖保持 808/810；设置页用例覆盖新增入口。
- 风险：这些设置项分散在多个分区，界面需要按现有设置页分区结构放置，不能新开一套平行设置页。

### T-B43 智能体令牌、模型配置与账户模型入口

- 对应问题：`ai_v2` 的 `resetAgentToken`、`updateAgentModelConfig` 与三个账户模型方法没有调用方。
- 状态：已完成（I-182 令牌重置、I-183 模型配置、I-184 账户模型增删改）。
- 交付：智能体页令牌重置入口、模型配置表单、账户模型增删改入口；状态层与用例。
- 验收：`report_api_coverage` 里这 5 个方法离开无调用方清单；页面用例覆盖入口。
- 风险：模型档位与账户的关系需要对照上游前端确认，避免把账户与模型概念合并。

### T-B44 智能体渠道配置入口

- 对应问题：`ai_v2` 六个渠道更新方法与微信渠道登录、读取、删除没有调用方。
- 状态：已完成（I-185 至 I-187：六个机器人渠道与微信渠道全部接到渠道页）。
- 交付：按渠道分区编辑飞书、Telegram、Discord、企业微信、钉钉、QQ 机器人配置；微信渠道扫码登录与解绑入口。
- 验收：9 个方法离开无调用方清单；渠道配置保存与解绑有状态层用例。
- 风险：扫码登录依赖外部通道，界面需要处理登录中与超时状态。

### T-B45 智能体插件、配对、会话与 TensorRT

- 对应问题：`ai_v2` 的插件安装与检查、配对批准、批量安装、Hermes 会话三条、TensorRT 五条、网站解绑、技能卸载、删除检查没有调用方。
- 状态：已完成（I-188 插件、I-189 配对、I-190 会话、I-191 TensorRT 删除、I-192 删除检查与解绑；批量安装转 T-B51）。
- 交付：插件页安装与检查按钮、配对批准入口、批量安装入口、会话管理页、TensorRT 模型管理页、网站解绑与技能卸载入口、删除前检查。
- 验收：14 个方法离开无调用方清单；每类入口有最小用例。
- 风险：TensorRT 与 Hermes 属于上游较新能力，需要先用接口测试确认真实返回。

### T-B46 数据库模块七个独立端点入口

- 对应问题：`database_v2` 的账户密码保存、授权概览、MySQL 与 PostgreSQL 删除前置检查、MongoDB 删除、Redis 命令行安装没有调用方。
- 状态：已完成（I-230 完成删除前置检查与详情页删除入口；I-231 核对账户密码重置、授权概览与 Redis 命令行安装入口均已存在，台账收尾）。
- 交付：数据库详情页的账户密码重置、授权概览入口、删除前检查对话框、MongoDB 删除入口、Redis 命令行安装入口。
- 验收：7 个方法离开无调用方清单；删除前检查有页面用例。
- 风险：删除前置检查返回资源占用列表，界面需要展示并允许强制删除。

### T-B47 文件模块四个独立端点入口

- 对应问题：`file_v2` 的解压、分片下载、回收站压缩、日志转换与分享检查没有调用方。
- 状态：已完成（解压、分片下载、回收站压缩、日志转换、分享详情入口已存在；压缩停止在 I-234、解压停止在 I-235 接入）。
- 交付：文件操作菜单的解压入口、大文件分片下载、回收站压缩入口、日志转换入口、分享链接检查。
- 验收：4 个方法离开无调用方清单；解压与分片下载有状态层用例。
- 风险：分片下载依赖平台下载能力，需要按平台判断可用性后再显示入口。

### T-B48 证书上传与推送入口

- 对应问题：`ssl_v2` 的 `uploadSSLFile` 与 `pushSslCertificate` 没有调用方，上游前端有对应操作。
- 状态：已完成（I-207 注销证书推送，I-208 证书上传对话框接入文件上传）。
- 交付：证书列表页的上传文件入口、证书详情页的推送入口；状态层与页面用例。
- 验收：2 个方法离开无调用方清单；上传与推送有状态层用例。
- 风险：上传使用 multiplart 表单，需要确认客户端文件选择在移动端与桌面端的可用性。

### T-B49 命令 CSV 导入入口

- 对应问题：`command_v2.uploadCommands` 没有调用方，上游前端有 CSV 导入命令的操作。
- 状态：已完成（I-205 命令导入预览改用服务端解析，客户端本地 CSV 解析删除）。
- 交付：命令库页的导入入口、文件选择与上传后的列表刷新；状态层与页面用例。
- 验收：方法离开无调用方清单；导入流程有状态层用例。
- 风险：CSV 模板格式需要与上游一致，导入失败时要展示逐行错误。

### T-B50 公共备份账户管理入口

- 对应问题：`backup_account_v2` 的四个公共备份账户方法没有调用方。
- 状态：已完成（I-202 判定为类型化实现的重复别名，四个映射式方法删除；公共账户入口已在备份账户页使用类型化方法）。
- 交付：备份账户页的公共账户分组，含创建、编辑、删除与 OneDrive 令牌刷新。
- 验收：4 个方法离开无调用方清单；创建与删除有状态层用例。
- 风险：公共备份账户与普通账户共用列表，需要按 `isPublic` 分组展示。

### T-B51 智能体批量安装的产品决策

- 对应问题：`ai_v2.batchInstallAgent` 没有调用方，上游前端源码里也没有调用方；请求体与单个创建几乎同字段。
- 状态：待决策（I-189 登记，I-209 定稿延后，待产品决策）。
- 重新评估条件：上游前端出现批量安装入口，或产品确认多智能体一键部署属于本应用范围。
- 待确认：批量安装的入口场景（多智能体一键部署还是模板批量复制）、名称与端口分配规则、失败回滚策略。
- 风险：没有上游交互参照，直接实现容易偏离真实产品流程。

### T-B52 数据库模块三个独立端点入口

- 对应问题：`database_v2` 的账户密码保存、授权概览、Redis 命令行安装没有调用方。
- 状态：已完成（I-196 完成密码端点归位与 Redis 命令行安装，I-197 完成授权概览）。
- 交付：数据库用户页密码重置、数据库授权概览、Redis 命令行安装入口。
- 验收：3 个方法离开无调用方清单。

### T-B53 文件转换日志入口

- 对应问题：`file_v2.convertFileLog` 没有调用方；分片下载与分享校验已在 I-198 按 AD-11 注销。
- 状态：已完成（I-199 校正模型，I-200 接入浏览器服务，I-201 接入转换面板）。
- 交付：文件转换页面的转换记录列表，展示源文件、目标格式与时间。

### T-B54 已安装应用排序入口

- 对应问题：`app_v2.updateInstalledAppSort` 没有调用方，上游前端有排序提交。
- 状态：已完成（I-206 已安装应用卡片菜单接入置顶，提交整表排序）。
- 交付：应用列表拖拽或排序提交，状态层与页面用例。

### T-B55 定时任务分组修改入口

- 对应问题：`cronjob_v2.updateCronjobGroup` 没有调用方，任务分组页缺少修改入口。
- 状态：已完成（I-203 在任务列表菜单接入分组修改，复用分组选择面板）。

### T-B56 SSH 设置保存入口

- 对应问题：`ssh_v2.updateSshSettings` 没有调用方，SSH 设置页不存在。
- 状态：已完成（I-204 判定为 `/settings/ssh` 本地连接保存的映射式别名，类型化实现在设置页使用，映射式方法删除）。

### T-B57 两个仅测试引用的调试页面去留

- 对应问题：`lib/features/apps/app_store_page.dart` 与 `lib/features/settings/api_test_page.dart` 在 `lib/` 内没有引用，只有界面测试使用，是否为调试入口需要人类决定。
- 状态：已完成（人类确认保留为调试与联调入口，允许清单已写清长期理由，孤立文件守卫 2 个已登记、0 个未登记）。
- 交付：确认保留时接入正式入口或在允许清单里写清长期理由；确认删除时同步删除界面测试并下调页面覆盖统计。
- 验收：允许清单只剩确实需要的条目；孤立文件守卫保持 0 个未登记。
- 风险：两个页面可能被开发调试使用，删除会失去现成的接口联调入口。

### T-B78 接口定义未收录路径分批核对

- 对应问题：P1-16（覆盖口径）。
- 前置：无。
- 状态：进行中（I-268 收紧来源并归类，I-269 删除终端客户端与七个无路由方法后剩 32 条）。
- 范围：按 `not_in_swagger_paths_audit.md` 的顺序核对旧版回退、终端工作区、智能体新能力、网站 SSL 与工具箱、零散单条路径的 Go 路由与调用方。
- 验收：每条路径有「旧版回退保留」「客户端自有协议」「接口定义滞后保留」或「删除」结论；报告脚本计数与清单一致。
- 风险：旧版回退删除会影响旧面板连接，需要产品确认支持范围。

### T-B79 零引用依赖与启动热路径

- 对应问题：P1-11（依赖卫生）、P1-12（首屏启动）。
- 前置：无。
- 状态：已完成（2026-12-13，提交 0368a408、03dc4056）。
- 范围：删除 8 个全仓零源码引用的直接依赖；玻璃 shader 预热改为 Flutter UI 且液态玻璃模式才执行；下载器初始化与更新检查移到首帧后；补启动阶段日志与 4 例预热策略测试。
- 验收：`flutter analyze` 0 issue；unit 1879 项、UI 729 项通过；macOS Debug/Release 构建通过；Release 包从 119 MB 降到 117 MB。
- 风险：Release 日志级别为 warning，启动阶段 info 日志在 Release 不可见，headless 秒数需在 Debug 或可观测构建复测。

### T-B80 单元门禁批量执行

- 对应问题：P1-13（反馈循环）。
- 前置：无。
- 状态：已完成（2026-12-13，提交 85510a69）。
- 范围：`runUnitTests` 从 57 次 `flutter test` 进程改为 5 次批量执行；保留模块过滤与逐文件失败定位；用例数保持一致。
- 验收：unit 1879 项通过、4 项跳过、0 失败；同机耗时从 564 秒降到 196 秒（负载波动时 196 至 385 秒）。
- 风险：多个 feature 批次并发执行会争用 Flutter ephemeral 链接，保持串行。

### T-B81 仓库只读查询缓存

- 对应问题：P1-14（重复远端读取）。
- 前置：无。
- 状态：已完成（2026-12-13，提交 2e7c0983）。
- 范围：`ReadQueryCache` 提供内存短期缓存、同键并发合并、失败不缓存、按前缀失效与服务器键隔离；仪表盘基础信息、节点、启动器、快捷入口与主机列表、主机树接入；分组继续使用 `GroupService` 既有服务器级缓存。
- 验收：缓存测试 8 例通过；仪表盘、主机、分组相关测试通过；unit 1887 项、UI 729 项通过。
- 风险：容器列表由 Service 直连 API，未纳入本轮缓存；页面级监听改造未做。

### T-B82 Shell 共享设施与原生写通道分离

- 对应问题：P1-4（跨层耦合）、P1-2（超大单文件）。
- 前置：T-B01、T-B14。
- 状态：可开始（本轮未执行）。
- 范围：上移 4 个高频 shell 共享设施并删除旧路径，把 `feature_to_shell` 从 158 降到 15 以内；按业务域分离 4,605 行写通道，清除超过 1,500 行的豁免。
- 验收：架构边界、超大文件守卫、unit 与 UI 全部通过；基线同步下调。
- 风险：141 处引用与 176 个通道方法，需要独立窗口期与四平台回归。
