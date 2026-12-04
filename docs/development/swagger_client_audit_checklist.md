# 客户端端点审计清单

> 生成方式：`dart run test/scripts/report_api_coverage.dart --per-client`
> 记录日期：2026-12-04（迭代 I-169）

清单按客户端文件列出路径数与调用处数，便于逐文件审计端点归属。路径数按文件里出现的不同路径计，调用处数按 `buildApiPath`、`primaryPath`、`legacyPath` 与辅助函数字面量出现次数计。总数与 `docs/development/api_coverage_inventory.md` 的 810 条路径、967 处调用一致的口径。

## 1. 客户端规模

| 客户端文件 | 路径数 | 调用处数 |
| --- | ---: | ---: |
| `ai_v2.dart` | 106 | 216 |
| `alert_v2.dart` | 15 | 30 |
| `app_v2.dart` | 34 | 68 |
| `auth_v2.dart` | 15 | 30 |
| `backup_account_v2.dart` | 26 | 62 |
| `command_v2.dart` | 16 | 34 |
| `compose_v2.dart` | 8 | 16 |
| `container_log_stream_v2.dart` | 1 | 2 |
| `container_v2.dart` | 61 | 130 |
| `cronjob_v2.dart` | 17 | 34 |
| `dashboard_v2.dart` | 12 | 28 |
| `database_v2.dart` | 64 | 130 |
| `disk_management_v2.dart` | 4 | 8 |
| `file_v2.dart` | 69 | 153 |
| `firewall_v2.dart` | 39 | 78 |
| `health_v2.dart` | 1 | 2 |
| `host_tool_v2.dart` | 8 | 20 |
| `host_v2.dart` | 25 | 40 |
| `logs_v2.dart` | 7 | 14 |
| `monitor_v2.dart` | 8 | 26 |
| `openresty_v2.dart` | 9 | 20 |
| `process_v2.dart` | 3 | 6 |
| `runtime_v2.dart` | 31 | 64 |
| `script_library_v2.dart` | 3 | 6 |
| `setting_v2.dart` | 54 | 114 |
| `ssh_v2.dart` | 18 | 38 |
| `ssl_v2.dart` | 22 | 46 |
| `system_group_v2.dart` | 8 | 16 |
| `task_log_v2.dart` | 3 | 6 |
| `terminal_v2.dart` | 23 | 50 |
| `toolbox_v2.dart` | 42 | 84 |
| `update_v2.dart` | 3 | 6 |
| `user_v2.dart` | 18 | 40 |
| `vm_v2.dart` | 40 | 80 |
| `website_group_v2.dart` | 1 | 2 |
| `website_v2.dart` | 90 | 188 |
| `xpack_model_downloader_v2.dart` | 15 | 30 |

## 2. 逐文件审计要点

审计一个客户端文件时按下面五项检查，每一项都能在运行时复现：

1. 路径归属：文件里每条 `buildApiPath` 的路径前缀是否属于该模块的 swagger tag；跨模块端点按 `docs/development/duplicate_endpoint_inventory.md` 的归属结论处理。
2. 调用方：`report_api_coverage.dart` 的「客户端方法无调用方」列表里，属于该文件的方法要么接到状态层与界面，要么删除。
3. 响应解析：返回体是否经 `ApiResponseParser` 统一处理，没有绕开解析器直接访问 `response.data` 的嵌套字段。
4. 会话与签名：`/core/auth/*` 生命周期端点是否只在 `lib/core/network/panel_session_client.dart` 里出现（AD-07）。
5. 重复定义：该文件里的路径是否同时出现在别的客户端；出现时以重复端点基线为准，只允许下调。

## 3. 当前存量

| 项目 | 数量 | 说明 |
| --- | ---: | --- |
| 路径总数 | 810 | 与 swagger 一致 |
| 已覆盖路径 | 808 | 剩余 2 条在 `test/scripts/api_coverage_exclusions.txt` |
| 客户端路径 | 907 | 同一路径被多个客户端定义时重复计入 |
| 重复端点 | 41 | `test/scripts/duplicate_endpoint_baseline.txt` |
| 无调用方方法 | 80 | 需要在后续批次接到界面或删除 |

## 4. 使用方式

- 新增端点前先按第 2 节五项检查现有客户端，避免把同一能力再写一遍。
- 每轮治理结束后运行 `report_api_coverage.dart --per-client` 刷新第 1 节数字；数字与脚本输出不一致时以脚本为准。
- 需要查看某文件全部端点时，用 `grep -n "buildApiPath" lib/api/v2/<文件>` 逐条核对归属。
