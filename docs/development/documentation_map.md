# 文档体系现状

> 配套主报告：[项目全景与架构体检报告](architecture_audit_20261203.md)
> 入口索引：[开发文档索引](index.md)，由脚本生成，包含现行文档、模块文档与归档统计。
> 记录日期：2026-12-03。统计范围：审查前 `docs/development` 顶层 41 份文档、38 个模块目录（175 份 Markdown、37,268 行），以及根目录的 `AGENTS.md`、`CLAUDE.md`、中英 README、`CHANGELOG.md`。本次新建的 4 份文档不计入这组统计。
> 说明：修改时间取自文件系统，最近提交时间取自 Git；两者不一致时以 Git 为准。

## 1. 现状判断

项目的文档数量已经超过大多数商业项目，但“文档多”没有转化为“事实清楚”。核心问题有三个：

1. 同一件事有多个文档同时在声明状态，且互相矛盾。
2. 大量历史文档没有退役，读者无法判断哪一份是当前事实。
3. 文档中的数字与代码脱节，且没有自动校验。

41 份既有顶层文档中，只有 11 份在 2026-11 之后修改过；23 份停留在 2026-05 到 2026-10；7 份早于 2026-05。真正持续维护的只有一个文件：`docs/development/modules/阶段总计划.md`（4,515 行）。本次新建的 4 份文档不计入这组统计。

## 2. 文档分层

### 2.1 现行事实类

这些文档描述当前系统，应该保留并持续维护。

| 文档 | 行数 | 最近提交 | 作用 | 状态 |
| --- | --- | --- | --- | --- |
| `AGENTS.md` | 531 | 2026-11-29 | 强制规则、分层、测试门禁、提交规范 | 权威，但部分条款没有被机器执行 |
| `CLAUDE.md` | 198 | 2026-11-29 | Claude Code 补充说明 | 与 AGENTS 有重复；数字过期 |
| `README.md` / `README.zh.md` | 699 / 670 | 2026-11-30 | 产品介绍、功能清单、构建命令 | 功能描述较新；模型数、客户端数、Retrofit 描述过期 |
| `docs/development/modules/阶段总计划.md` | 4,515 | 2026-11-30 | 批次状态、验证证据 | 唯一实时状态源，但由多份文档拼接，结构重复 |
| `docs/development/cross_platform_ui_governance.md` | 316 | 2026-11-25 | 跨平台 UI 策略 | 部分内容仍停留在早期状态 |
| `docs/development/architecture_map.md` | 新建 | 2026-12-03 | 架构地图与数据流 | 本次新建，治理后需同步更新 |
| `docs/development/architecture_audit_20261203.md` | 新建 | 2026-12-03 | 全景与体检报告 | 本次新建 |
| `docs/development/governance_backlog.md` | 新建 | 2026-12-03 | 治理任务池 | 本次新建 |
| `docs/development/architecture_governance_log.md` | 新建 | 2026-12-03 | 逐轮迭代记录 | 本次新建 |
| `docs/development/architecture_governance_roi.md` | 新建 | 2026-12-03 | ROI 排序与执行顺序 | 本次新建 |
| `docs/development/architecture_decisions.md` | 新建 | 2026-12-04 | 已定与待决策的架构选择 | I-100 新建 |
| `docs/development/api_coverage_inventory.md` | 新建 | 2026-12-04 | 接口定义与客户端与界面入口的差集清单 | I-139 新建，随恢复批次更新 |
| `docs/development/page_coverage_inventory.md` | 新建 | 2026-12-04 | 页面与自动化用例的差集清单 | I-140 新建，随页面用例批次更新 |
| `docs/development/harmonyos_build_and_sideload.md` | 257 | 2026-11-22 | HarmonyOS 构建与安装 | 现行操作指南 |
| `docs/development/development_environment_setup.md` | 476 | 2026-11-22 | 开发环境准备 | 现行操作指南 |
| `docs/development/developer_knowledge_mcp.md` | 61 | 2026-11-22 | 外部知识 MCP 使用 | 现行工具说明 |
| `docs/development/multi_panel_adapter_requirements.md` | 260 | 2026-11-21 | 多面板适配需求 | 需求记录，部分已实现 |
| `docs/development/native_track_gap_requirements.md` | 211 | 2026-11-22 | 原生轨道缺口 | 需求记录 |
| `docs/development/windows_native_architecture.md` | 478 | 2026-11-20 | Windows 原生宿主架构 | 现行架构说明 |
| `docs/development/swagger_adaptation_status_checklist.md` | 125 | 2026-11-21 | 接口适配检查清单 | 近期维护 |
| `docs/development/archive/platform_matrix_status.md` | 59 | 2026-09-08 | 平台矩阵状态 | 已归档；内容过期 |
| `docs/development/archive/panel_infrastructure_handoff.md` | 89 | 2026-11-21 | 多面板基础设施交接 | 已归档；内容已被后续实现覆盖 |
| `docs/development/archive/native_ui_adaptation_workflow.md` | 188 | 2026-11-18 | 原生 UI 批量适配流程 | 已归档；与 AGENTS 工作流章节重复 |

### 2.2 历史证据类

这些文档记录了某个阶段的分析、设计或复盘，仍有参考价值，但不应该作为当前状态源。建议统一移入 `docs/development/archive/`，并在顶部加一行“仅历史参考”。

| 文档 | 行数 | 最近提交 | 内容 |
| --- | --- | --- | --- |
| `archive/README.md` | 新建 | 2026-12-03 | 历史文档归档索引 | 本次新建 |
| `archive/module-adapter-deep-analysis.md` | 14,199 字节 | 2026-11-15 | 旧模块适配深度分析 | 已归档 |
| `archive/module-feature-planning.md` | 25,362 字节 | 2026-11-15 | 旧模块功能规划 | 已归档 |
| `archive/30day_retrospective.md` | 298 | 2026-05-11 | 30 天总复盘；自评 100% 完成，但同文档 checklist 有 9 类为 0% |
| `archive/api_adapter_report.md` | 217 | 2026-02-13 | V2 接口适配报告 |
| `archive/api_coverage.md` | 289 | 2026-04-02 | 旧覆盖度统计：26 个客户端、31 个模型、425 个端点 |
| `archive/api_mapping.md` | 2,059 | 2025-09-12 | 最早的接口映射表 |
| `archive/apple_native_split_design.md` | 704 | 2026-05-08 | Apple 原生轨道文件分层设计 |
| `archive/apple_semantic_alignment_v1.md` | 182 | 2026-05-08 | Apple 语义一致性审计 |
| `archive/ci_run_manual.md` | 217 | 2026-05-11 | 旧 CI 运行手册 |
| `archive/code_review_process.md` | 27 | 2026-02-14 | 旧代码评审流程 |
| `archive/data_model_design.md` | 1,350 | 2025-09-12 | 早期数据模型设计 |
| `archive/doc_sync_report.md` | 96 | 2026-05-11 | 旧文档同步验证报告 |
| `archive/dual_track_audit_report.md` | 417 | 2026-05-08 | 双轨审计报告 |
| `archive/exception_approval_template.md` | 31 | 2026-05-11 | 例外审批模板，未见实际使用记录 |
| `archive/governance_sync_record.md` | 30 | 2026-08-28 | 治理同步记录 |
| `archive/material_you_design_guide.md` | 872 | 2025-09-12 | 早期 M3 设计指南 |
| `archive/project_roadmap.md` | 431 | 2026-04-02 | 旧路线图：版本 0.5.0-alpha，与当前 0.6.2 脱节 |
| `archive/regression_report_round1.md` | 未统计 | 2026-05-11 | 回归报告 |
| `archive/regression_report_round2.md` | 未统计 | 2026-05-11 | 回归报告 |
| `archive/release_candidate_review.md` | 未统计 | 2026-05-11 | 发布候选评审 |
| `archive/requirement_tracking_matrix.md` | 未统计 | 2026-04-02 | 旧需求跟踪矩阵 |
| `archive/requirements_analysis.md` | 361 | 2025-09-12 | 早期需求分析 |
| `archive/s2_module_completion_list.md` | 未统计 | 2026-04-02 | S2 阶段模块完成清单 |
| `archive/s2_regression_results.md` | 未统计 | 2026-04-02 | S2 回归结果 |
| `archive/s2_risk_residual_list.md` | 未统计 | 2026-04-02 | S2 剩余风险 |
| `archive/s2_route_cleanup_list.md` | 未统计 | 2026-04-02 | S2 路由清理清单 |
| `archive/todo_wip.md` | 未统计 | 2026-04-02 | 旧功能待办；仍写运行时、防火墙待建设，实际已实现 |
| `archive/ui_api_gap_review.md` | 未统计 | 2026-04-02 | 旧 UI 与接口差异审查 |
| `archive/ui_design_specification.md` | 1,774 | 2025-09-12 | 早期 UI 设计规范 |
| `archive/ui_flow_design.md` | 593 | 2026-04-02 | 早期界面流程 |
| `archive/ui_revamp_notes.md` | 未统计 | 2026-04-02 | 旧界面改造记录 |
| `archive/windows_interaction_capabilities.md` | 未统计 | 2026-05-08 | Windows 交互能力记录 |
| `archive/module_planning_index.md` | 386 | 2026-04-02 | 旧模块规划索引：版本 0.5.0-alpha，114 个模型 |
| `docs/en/TESTING.md`、`docs/zh-CN/TESTING.md` | 425 | 2026-12-03 | 已更新为 3,000+ 用例与 9.9% unit 子集覆盖率基线 |

### 2.3 模块目录文档

`docs/development/modules/` 下有 38 个业务模块目录，共 175 份 Markdown、37,268 行。内容主要是接口分析、上游对照、测试计划与设计说明。

| 类型 | 例子 | 现状 |
| --- | --- | --- |
| 接口分析 | `文件管理/file_api_analysis.md`、`容器管理/container_api_analysis.md` | 早期基于 swagger 的逐端点分析，仍可查，但不能当最新接口约定 |
| 测试计划 | `文件管理/file_test_plan.md`（1,674 行） | 记录当时的测试设计 |
| 设计与导航 | `系统设置/应用设置导航.md` | 部分仍被阶段总计划引用 |
| 批次证据 | 多数内容已并入 `阶段总计划.md` | 单独文件重复 |

这些目录缺的是状态标记，内容质量本身问题不大。读者无法从文件名判断它是现行设计、历史分析，还是已被替代。

## 3. 明面上的矛盾

以下矛盾都已在代码或文档中核对，属于会直接误导人的类型。

| 编号 | 矛盾 | 证据 |
| --- | --- | --- |
| C1 | README 与 CLAUDE 写 77 个模型文件，实际 135 个 | `README.md:255`、`CLAUDE.md:13`；`lib/data/models` 135 个非生成文件 |
| C2 | README 与 CLAUDE 写 39 个 API 客户端，实际 40 个文件 | `README.md:198`、`CLAUDE.md:14`；`lib/api/v2` 40 个类 |
| C3 | README 写 425+ 端点，代码中出现 861 个不同路径、1,002 处路径调用 | `README.md:71`、`:194`；`buildApiPath` 统计 |
| C4 | README 写“Retrofit 生成类型安全客户端”，代码中 Retrofit 使用为 0 | `README.md:551`、`:600`、`:643`；`lib/` 无 `@RestApi` |
| C5 | CODE_WIKI 写认证使用 MD5，实际是 HMAC-SHA256 | I-27 已修正为 HMAC-SHA256；见 `docs/CODE_WIKI.md` 认证章节 |
| C6 | 30 天复盘写任务完成率 100%，同文档 checklist 有 9 类 0%、1 类 8.3% | `docs/development/archive/30day_retrospective.md:88-112` |
| C7 | 平台矩阵写 HarmonyOS“占位/未启动”，实际有 116 个 ArkTS 文件、28,066 行原生界面，AGENTS 将其定为一等目标 | `docs/development/archive/platform_matrix_status.md:16`；`AGENTS.md:349` |
| C8 | 模块规划索引写版本 0.5.0-alpha、114 个模型、1000 行上限，实际 0.6.2、135 个模型、1500 行上限 | `docs/development/archive/module_planning_index.md:12`；`pubspec.yaml:19`；`AGENTS.md:371` |
| C9 | 旧 API 覆盖文档写 26 个客户端、31 个模型，实际 39 个客户端、135 个模型 | `docs/development/archive/api_coverage.md:8-9` |
| C10 | `.env.example` 写 MD5 签名公式，实现是 HMAC-SHA256 | `.env.example:12`；`onepanel_auth_headers.dart:23` |
| C11 | 阶段总计划内部重复：“文档定位”“规范源与约束”“阶段目标”“当前问题基线”各出现两次 | `阶段总计划.md:3` 与 `:1786`、`:735` 与 `:1799`、`:783` 与 `:1846`、`:820` 与 `:1980` |
| C12 | `archive/todo_wip.md` 写运行时、防火墙、备份账户待建设，实际这些模块已交付并有测试 | `docs/development/archive/todo_wip.md`；`lib/features/runtimes`、`firewall`、`backups` |
| C13 | `docs/en/TESTING.md` 写 124 个用例与 80% 覆盖率目标，实际约 3,192 个用例、无覆盖率门禁 | I-27 已更新为 3,000+ 用例与 9.9% unit 覆盖率基线 |
| C14 | AGENTS 写“当前功能批次唯一计划入口是阶段总计划”，但 `project_roadmap`、`module_planning_index`、`api_coverage` 仍在声明状态 | `AGENTS.md` 计划章节；上述四份文档 |

## 4. 阶段总计划的特殊问题

`阶段总计划.md` 是当前唯一持续维护的状态文档，但它本身也需要治理。

- 4,515 行，由至少三份文档拼接：顶部台账、Phase 1 收口摘要与规范、Phase 2 完整主计划、底部批次日志。
- 章节重复：文档定位、规范源、阶段目标、问题基线各出现两次。
- 台账部分 77 个批次行，状态统计为 63 个 `verified`、4 个 `in_progress`、4 个 `blocked`、5 个 `planned`、1 个带补充说明。
- 多个 `in_progress` 批次写“待提交后更新为 verified”，而工作区有 164 个未提交文件，说明“台账状态”与“Git 状态”没有同步。
- 台账中记录的门禁结果非常详细，但当前工作区没有重新执行，不能直接当作现状。

建议把它分成三份：`阶段总计划`（只保留批次状态与验收证据）、`历史批次归档`（已完成且不再变更的批次）、`规范与流程`（从里面抽出的通用规范，迁入 `AGENTS.md` 或独立文档）。分开后，台账只回答“现在做到哪里”，不回答“为什么这样设计”。

## 5. 文档治理建议

### 5.1 三类文档，各司其职

| 类型 | 内容 | 维护方式 | 位置 |
| --- | --- | --- | --- |
| 现行事实 | 规则、架构、操作指南、当前计划 | 人工维护，变化时同一提交更新 | `AGENTS.md`、`docs/development/*.md` 顶层 |
| 历史证据 | 复盘、审计、旧设计、旧路线图 | 只归档，不再更新 | `docs/development/archive/` |
| 自动生成 | API 覆盖、模型清单、模块清单、文档索引 | 脚本生成，CI 校验 | `docs/generated/` 或构建产物 |

### 5.2 每份文档必须有一个状态标记

建议在文档顶部统一加三行：

- 状态：现行 / 历史 / 生成
- 权威范围：这份文档能作为哪些事实的依据
- 最后核对日期与对应提交

没有状态标记的文档，默认视为历史文档。

### 5.3 数字不手写

README、CLAUDE、架构地图、阶段总计划中的模型数、客户端数、模块数、端点数、测试数，全部改为脚本输出或引用脚本结果。脚本放在 `scripts/` 或 `test/scripts/`，纳入 CI。

### 5.4 文档同步检查改为内容校验

当前 `doc-sync-check` 依赖修改时间，实际无法判断内容是否同步。建议改为：

- 规则变更时，检查 `AGENTS.md`、`CLAUDE.md`、`.kiro/steering` 是否同时出现同一章节标题。
- 数字类声明从脚本读取，不与手写值比较。
- 阶段总计划的 `verified` 批次必须存在对应提交号，缺失即失败。

### 5.5 归档清单

已归档到 `docs/development/archive/`：

- `archive/project_roadmap.md`
- `archive/todo_wip.md`
- `archive/module_planning_index.md`
- `archive/module-adapter-deep-analysis.md`
- `archive/module-feature-planning.md`
- `archive/30day_retrospective.md`
- `archive/dual_track_audit_report.md`
- `archive/doc_sync_report.md`
- `archive/release_candidate_review.md`
- `archive/regression_report_round1.md`
- `archive/regression_report_round2.md`
- `archive/api_mapping.md`
- `archive/ui_design_specification.md`
- `archive/material_you_design_guide.md`
- `archive/data_model_design.md`
- `archive/s2_route_cleanup_list.md`
- `archive/api_coverage.md`
- `archive/s2_module_completion_list.md`
- `archive/s2_regression_results.md`
- `archive/s2_risk_residual_list.md`
- `archive/governance_sync_record.md`
- `archive/ui_flow_design.md`
- `archive/ui_revamp_notes.md`
- `archive/windows_interaction_capabilities.md`
- `archive/requirements_analysis.md`
- `archive/api_adapter_report.md`
- `archive/apple_native_split_design.md`
- `archive/apple_semantic_alignment_v1.md`
- `archive/ci_run_manual.md`
- `archive/code_review_process.md`
- `archive/exception_approval_template.md`
- `archive/native_ui_adaptation_workflow.md`
- `archive/panel_infrastructure_handoff.md`
- `archive/platform_matrix_status.md`
- `archive/requirement_tracking_matrix.md`
- `archive/ui_api_gap_review.md`

仍待归档：

- 无

`docs/en/TESTING.md` 与 `docs/zh-CN/TESTING.md` 已更新为当前测试门禁说明，继续作为现行操作指南保留。

归档时保留原文，不删除内容；在文件顶部加“仅历史参考，当前事实见……”并指向现行文档。

## 6. 本次新建的文档如何维护

| 文档 | 维护时机 | 维护者 |
| --- | --- | --- |
| `architecture_map.md` | 分层、模块、UI 轨道、登记点发生变化时 | 完成对应治理批次的人 |
| `architecture_audit_20261203.md` | 每完成一个阶段后更新“现状”与“问题状态”，保留历史判断 | 项目负责人 |
| `governance_backlog.md` | 任务领取、完成、依赖变化时 | 领取任务的人 |
| `architecture_decisions.md` | 决策确立、推翻或新增待决策项时 | 做决定的人 |
| `documentation_map.md` | 文档归档、新建、状态变化时 | 文档维护者 |

如果这四份文档也开始过期，说明治理没有形成闭环。它们应当保持简短，随治理进度更新。
