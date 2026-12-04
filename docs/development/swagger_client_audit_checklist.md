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
| 无调用方方法 | 63 | 需要在后续批次接到界面或删除；`setting_v2` 已清零，`database_v2` 与 `file_v2` 的重复方法已在 I-179 删除 |

## 4. `setting_v2` 抽查记录

抽查范围：54 条路径、12 个无调用方方法。结论是这 12 条端点里，10 条是「服务端提供、客户端没有界面入口」的能力，2 条（单键读取、描述保存）上游前端也没有调用方。I-171 至 I-174 把端口设置、绑定地址、文件历史、终端 AI 与文件 AI 接到界面，I-175 删除单键读取与描述保存，I-176 把 SSH 连接检查接到终端设置页，I-177 删除与类型化入口重复的全量读取；`setting_v2` 的无调用方方法清零，T-B42 完成。

| 方法 | 路径 | 判定 | 处理 |
| --- | --- | --- | --- |
| `updatePortSettings` | `/core/settings/port/update` | 端口设置保存与绑定地址已在 I-171 接到面板设置页 | 已完成 |
| `updateBindSettings` | `/core/settings/bind/update` | 同上 | 已完成 |
| `getSettingByKey` | `/settings/get/{key}` | 上游前端没有调用方；路径也不在 swagger 里 | 已在 I-175 删除客户端方法 |
| `searchSettings` | `/settings/search` | 与 `/core/settings/search` 重复的全量读取，应用以类型化入口为唯一来源 | 已在 I-177 删除客户端方法，端点进排除清单 |
| `saveDescription` | `/settings/description/save` | 上游前端没有调用方；路径保留在排除清单里等产品结论 | 已在 I-175 删除客户端方法与请求模型 |
| `searchFileHistory` | `/settings/file-history/search` | 文件历史设置已在 I-172 接到面板设置页 | 已完成 |
| `updateFileHistory` | `/settings/file-history/update` | 同上 | 已完成 |
| `searchFilesAi` | `/settings/files/ai/search` | 文件 AI 设置已在 I-174 接到面板设置页 | 已完成 |
| `updateFilesAi` | `/settings/files/ai/update` | 同上 | 已完成 |
| `searchTerminalAi` | `/settings/terminal/ai/search` | 终端 AI 设置已在 I-173 接到终端设置页 | 已完成 |
| `updateTerminalAi` | `/settings/terminal/ai/update` | 同上 | 已完成 |
| `checkSshConnection` | `/settings/ssh/check` | 终端设置页的「测试已保存的连接」已在 I-176 接到界面，返回类型改为布尔 | 已完成 |

重名导致的误判风险：`deleteBackupAccount`、`getBackupAccountOptions` 这类方法名在备份模块也存在，按名字查调用方会误判为「有调用方」。抽查时逐个看 `lib/` 里调用点使用的 API 实例类型，`setting_v2` 的聚合读取只保留设置页与原生通道真实使用的那几个。

## 5. 使用方式

- 新增端点前先按第 2 节五项检查现有客户端，避免把同一能力再写一遍。
- 每轮治理结束后运行 `report_api_coverage.dart --per-client` 刷新第 1 节数字；数字与脚本输出不一致时以脚本为准。
- 需要查看某文件全部端点时，用 `grep -n "buildApiPath" lib/api/v2/<文件>` 逐条核对归属。
