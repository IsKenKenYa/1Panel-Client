# 无调用方方法清单

> 生成方式：`dart run test/scripts/report_api_coverage.dart` 第 5 节
> 记录日期：2026-12-05（迭代 I-178）

清单记录「客户端有方法、代码里没有调用方」的存量。总数 4 个，全部是契约保留项：上游前端使用或接口定义要求存在客户端方法，应用内界面尚未建设。私有方法与客户端内部互相调用都不计入统计。契约保留项登记在 `test/scripts/no_caller_exclusions.txt`，未登记的无调用方方法会使 `report_api_coverage --strict` 失败。

## 1. 按客户端分布

| 客户端 | 无调用方方法数 |
| --- | ---: |
| `ai_v2.dart` | 1 |
| `auth_v2.dart` | 1 |
| `script_library_v2.dart` | 2 |
| `database_v2.dart` | 0 |
| `file_v2.dart` | 0 |
| `ssl_v2.dart` | 0 |
| `backup_account_v2.dart` | 0 |
| `command_v2.dart` | 0 |
| `app_v2.dart` | 0 |
| `ssh_v2.dart` | 0 |
| `cronjob_v2.dart` | 0 |

## 2. `ai_v2` 分类

按能力簇归并，路径全部只出现在 `ai_v2`，没有重复定义。

| 能力簇 | 方法 | 现状 | 处理 |
| --- | --- | --- | --- |
| 智能体令牌与模型 | `resetAgentToken`、`updateAgentModelConfig` | 令牌重置与模型配置都已在 I-182、I-183 接到智能体页 | 已完成 |
| 账户模型 | `createAgentAccountModel`、`updateAgentAccountModel`、`deleteAgentAccountModel` | 已在 I-184 接到账户模型管理页 | 已完成 |
| 渠道配置 | `updateAgentFeishuConfig`、`updateAgentTelegramConfig`、`updateAgentDiscordConfig`、`updateAgentWecomConfig`、`updateAgentDingTalkConfig`、`updateAgentQQBotConfig` | 六个渠道都已在 I-185、I-186 接到渠道页 | 已完成 |
| 微信渠道 | `loginAgentWeixinChannel`、`getWeixinChannel`、`deleteAgentChannel` | 已在 I-187 接到渠道页：扫码登录走任务日志，解绑带二次确认 | 已完成 |
| 插件 | `installAgentPlugin`、`checkAgentPlugin` | 已在 I-188 接到渠道页：检查各渠道插件状态，未安装时提供安装入口 | 已完成 |
| 配对与批量 | `approveAgentChannelPairing`、`batchInstallAgent` | 配对批准已在 I-189 接到渠道卡片；批量安装上游前端没有调用方，按产品决策处理（T-B51） |

| Hermes 会话 | `searchHermesChatSessions`、`deleteHermesChatSessions`、`renameHermesChatSession` | 已在 I-190 接到会话管理页 | 已完成 |
| TensorRT 模型 | `createTensorRtLlm`、`deleteTensorRtLlm`、`operateTensorRtLlm`、`searchTensorRtLlm`、`updateTensorRtLlm` | 五个端点既不在接口定义里，上游前端也没有调用方，I-191 删除客户端方法 | 已完成 |

| 其他 | `unbindAgentWebsite`、`uninstallAgentSkill`、`checkAgentDelete` | 已在 I-192 接到智能体页：解绑网站、技能卸载页、删除前依赖检查 | 已完成 |

说明：`app_v2` 里与配对批准路径重复的 `approveChannelPairing` 已在 I-178 删除，端点由 `ai_v2.approveAgentChannelPairing` 保留。

## 3. 处理原则

1. 路径只出现一次、能力在产品形态里存在的：补状态层与界面入口。
2. 路径重复的：先确定归属客户端，再删除另一处。
3. 上游前端与产品都没有消费场景的：删除客户端方法，端点写进 `api_coverage_exclusions.txt` 并写明理由，不做静默保留。
4. 每个批次完成后重跑 `report_api_coverage.dart`，数字以脚本为准。

## 4. 关联任务

| 任务 | 范围 |
| --- | --- |
| T-B43 | 智能体令牌、模型配置、账户模型 |
| T-B44 | 六个渠道配置与微信渠道登录/解绑 |
| T-B45 | 插件、配对、批量安装、Hermes 会话、TensorRT、网站解绑、技能卸载、删除检查 |

## 5. `database_v2` 与 `file_v2` 删除记录（I-179）

两条重复路径在同一客户端里各写了两个方法，删除没有调用方的那一份，路径仍由另一个方法覆盖，接口覆盖数字不变。

| 客户端 | 删除方法 | 路径 | 保留的权威方法 |
| --- | --- | --- | --- |
| `file_v2` | `downloadFileWithRequest`（已标注废弃） | `/files/download` | `downloadFile`（GET 字节流，SSH 与文件浏览在用） |
| `file_v2` | `batchDeleteFiles` | `/files/batch/del` | `deleteFiles` |
| `file_v2` | `reduceRecycleBin` | `/files/recycle/reduce` | `restoreRecycleBinFile`（上游用同一路径做恢复） |
| `database_v2` | `checkDatabaseExists` | 无独立路径（包装 `searchDatabases`） | `searchDatabases` |
| `database_v2` | `getDatabaseTypes` | 无请求（直接返回枚举） | `DatabaseType.values` |

`database_v2` 剩下的 7 个方法都是独立能力（账户密码保存、授权概览、三类删除前置检查、Redis 命令行安装），路径各只有一份，登记为 T-B46；`file_v2` 剩下的 4 个是解压、分片下载、回收站压缩、日志转换与分享检查，登记为 T-B47。

## 6. `monitor_v2` 与 `ssl_v2` 处理记录（I-180）

| 客户端 | 处理 | 方法 | 依据 |
| --- | --- | --- | --- |
| `monitor_v2` | 删除 | `searchGPU` | 与同文件的 `searchGpuRaw` 访问同一路径，后者有调用方 |
| `monitor_v2` | 删除 | `getAllMetrics`、`getBaseMetrics`、`getIOMetrics`、`getNetworkMetrics` | 四个方法都只把参数转给 `search`，属于浅层转发 |
| `ssl_v2` | 删除 | `importSslCertificate` | 上游前端没有调用方，证书导入走上传与推送 |
| `ssl_v2` | 删除 | `reloadSystemSsl` | 上游前端没有调用方 |
| `ssl_v2` | 保留 | `uploadSSLFile`、`pushSslCertificate` | 上游前端有调用，应用侧缺界面入口，登记 T-B48 |

`monitor_v2` 的无调用方方法清零，`ssl_v2` 剩 2 个待接界面。

## 7. `command_v2` 与 `backup_account_v2` 处理记录（I-181）

| 客户端 | 处理 | 方法 | 依据 |
| --- | --- | --- | --- |
| `command_v2` | 删除 | `getCommandTreeByType` | 只把参数转给 `getCommandTree`，浅层转发 |
| `command_v2` | 删除 | `getCommandByType` | 与 `getCommand` 访问同一路径 `/core/commands/command`，且该路径不在 swagger 里 |
| `command_v2` | 删除 | `syncScript` | 与 `script_library_v2` 的同步方法重复，后者有调用方 |
| `command_v2` | 保留 | `uploadCommands` | 上游前端有 CSV 导入命令的操作，应用侧缺入口，登记 T-B49 |
| `backup_account_v2` | 删除 | `createBackupAccountCore`、`deleteBackupAccountCore`、`updateBackupAccountCore`、`refreshOneDriveToken` | 与类型化的公共账户方法访问同一路径，公共账户操作已经在备份账户页使用类型化方法，这四个映射式方法在 I-202 删除 |

## 3. 契约保留项

| 客户端 | 方法 | 原因 |
| --- | --- | --- |
| `script_library_v2` | `createScript`、`updateScript` | 脚本创建与更新由上游前端使用，应用内脚本库暂无创建与编辑入口；接口定义要求存在客户端方法 |
| `auth_v2` | `updateCurrentUser` | 当前用户资料更新由上游前端使用，应用内暂无资料编辑入口 |
| `ai_v2` | `batchInstallAgent` | 批量安装上游前端没有调用方，按 AD-13 保留不实现 |
