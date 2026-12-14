# 开发文档索引

> 本文件由 `test/scripts/generate_doc_index.dart` 生成，请勿手工编辑。
> 校验命令：`dart run test/scripts/generate_doc_index.dart --check`

## 治理与现行文档

| 文档 | 行数 | 标题 |
| --- | --- | --- |
| `api_coverage_inventory.md` | 108 | V2 接口覆盖清单 |
| `api_request_body_inventory.md` | 57 | 请求体字段清单 |
| `api_timeout_policy.md` | 101 | 接口超时策略 |
| `architecture_audit_20261203.md` | 687 | KenPanel 项目全景与架构体检报告 |
| `architecture_decisions.md` | 199 | 架构决策记录 |
| `architecture_governance_log.md` | 12081 | 架构治理迭代记录 |
| `architecture_governance_roi.md` | 143 | 架构治理 ROI 排序（2026-12-13，I-270 更新） |
| `architecture_map.md` | 399 | KenPanel 架构地图与数据流 |
| `cross_feature_dependencies.md` | 73 | 功能模块之间的横向依赖 |
| `cross_platform_ui_governance.md` | 316 | Cross-Platform UI Governance |
| `developer_knowledge_mcp.md` | 61 | Developer Knowledge MCP 使用指南 |
| `development_environment_setup.md` | 476 | 1Panel 移动端APP - 开发环境设置文档 |
| `documentation_map.md` | 229 | 文档体系现状 |
| `duplicate_endpoint_inventory.md` | 81 | 重复端点清单 |
| `duplicate_function_inventory.md` | 54 | 重复函数清单 |
| `duplicate_type_inventory.md` | 86 | 同名类型清单 |
| `entropy_governance_progress.md` | 3302 | 架构降熵进度与任务池 |
| `envelope_unwrapping_inventory.md` | 72 | 信封解包清单 |
| `error_presentation_inventory.md` | 58 | 错误文案呈现清单 |
| `goal_v2_acceptance_report.md` | 174 | Goal v2 验收报告（2026-12-15） |
| `governance_backlog.md` | 925 | 治理任务池 |
| `guard_reference.md` | 95 | 门禁脚本参考 |
| `harmonyos_build_and_sideload.md` | 256 | HarmonyOS 构建与侧载指南 |
| `module_layout_template.md` | 63 | 功能模块目录模板 |
| `multi_panel_adapter_requirements.md` | 260 | KenPanel 多面板适配器架构改造需求 |
| `native_track_gap_requirements.md` | 211 | iOS 与 macOS 原生轨道缺口修复需求 |
| `no_caller_method_inventory.md` | 101 | 无调用方方法清单 |
| `not_in_swagger_paths_audit.md` | 181 | 接口定义未收录路径核对清单 |
| `page_coverage_inventory.md` | 78 | 页面覆盖清单 |
| `performance_capability_100x_plan.md` | 387 | 系统能力百倍提升方案（探索报告） |
| `platform_capability_matrix.md` | 59 | 平台能力开关与界面行为对照 |
| `swagger_adaptation_status_checklist.md` | 125 | Swagger 适配状态清单 |
| `swagger_client_audit_checklist.md` | 95 | 客户端端点审计清单 |
| `windows_native_architecture.md` | 478 | Windows 原生轨道架构设计 |

## 模块文档

模块文档按目录聚合。模块当前状态以 `modules/阶段总计划.md` 为准，
各模块目录下的索引与设计文档只作为背景与证据。

| 模块目录 | 文档数 | 入口文档 |
| --- | --- | --- |
| `modules` | 7 | `阶段总计划.md` |
| `modules/AI管理` | 5 | `ai_module_index.md` |
| `modules/SSH管理` | 5 | `ssh_module_index.md` |
| `modules/SSL证书管理` | 6 | `ssl_module_index.md` |
| `modules/audit` | 8 | `phaseA_summary_2026-04-12.md` |
| `modules/compose` | 1 | `compose_api_analysis.md` |
| `modules/openresty` | 1 | `openresty_api_analysis.md` |
| `modules/主机管理` | 5 | `host_module_index.md` |
| `modules/仪表盘` | 5 | `dashboard_module_index.md` |
| `modules/任务日志` | 4 | `tasklog_module_index.md` |
| `modules/健康检查` | 1 | `health_api_analysis.md` |
| `modules/告警中心` | 1 | `alert_api_analysis.md` |
| `modules/命令管理` | 7 | `command_module_index.md` |
| `modules/备份管理` | 1 | `backup_module_index.md` |
| `modules/备份账户管理` | 5 | `backup_account_module_index.md` |
| `modules/容器管理` | 5 | `container_module_index.md` |
| `modules/容器编排` | 4 | `container_orchestration_module_index.md` |
| `modules/工具箱` | 5 | `toolbox_module_index.md` |
| `modules/应用管理` | 5 | `app_module_index.md` |
| `modules/数据库管理` | 5 | `database_module_index.md` |
| `modules/文件管理` | 6 | `file_module_index.md` |
| `modules/日志管理` | 5 | `log_module_index.md` |
| `modules/模型下载器` | 1 | `xpack_api_analysis.md` |
| `modules/监控管理` | 11 | `monitor_module_index.md` |
| `modules/系统分组` | 5 | `system_group_module_index.md` |
| `modules/系统设置` | 7 | `setting_module_index.md` |
| `modules/网站SSL证书` | 5 | `website_ssl_module_index.md` |
| `modules/网站域名管理` | 5 | `website_domain_module_index.md` |
| `modules/网站管理-OpenResty` | 12 | `website_module_index.md` |
| `modules/网站配置管理` | 5 | `website_config_module_index.md` |
| `modules/脚本库管理` | 2 | `script_library_module_index.md` |
| `modules/虚拟机管理` | 1 | `vm_api_analysis.md` |
| `modules/计划任务管理` | 5 | `cronjob_module_index.md` |
| `modules/认证管理` | 5 | `auth_module_index.md` |
| `modules/设备管理` | 5 | `device_module_index.md` |
| `modules/运维中心` | 1 | `operations_center_module_index.md` |
| `modules/运行时管理` | 5 | `runtime_module_index.md` |
| `modules/进程管理` | 5 | `process_module_index.md` |
| `modules/防火墙管理` | 5 | `firewall_module_index.md` |

## 归档文档

归档文档共 37 份，清单与归档原因见 [`archive/README.md`](archive/README.md)。
归档文档仅作历史参考，不作为当前事实来源。
