# V2 接口覆盖清单

> 生成方式：`dart run test/scripts/report_api_coverage.dart`（只输出报告，不阻断提交）
> 接口定义来源：`docs/OpenSource/1Panel/core/cmd/server/docs/swagger.json`（只读）
> 统计日期：2026-12-04

这份文档记录「接口定义里有、客户端里有、界面能用到」三者之间的差集，用于把端点覆盖率推到 100%。

## 1. 当前数字

| 项目 | 数值 | 口径 |
| --- | --- | --- |
| V2 接口模块 | 58 | swagger 每个接口的 `tags` 去重 |
| 接口路径 | 810 | swagger `paths` 去重，路径参数统一归一为 `{}` |
| 客户端路径 | 873 | `lib/api/v2` 的 `buildApiPath` 与 `primaryPath`/`legacyPath`，加上会话传输 `panel_session_client.dart` 的 `/core/auth/*` 路径，去重 |
| 已覆盖 | 793 | 两边路径集合的交集，覆盖率 97.9% |
| 未覆盖 | 17 | 见第 2 节 |
| 客户端有、接口定义没有 | 80 | 见第 4 节 |
| 客户端方法无调用方 | 81 | 方法名在 `lib/`（去掉 `lib/api/v2`）、`test/`、`integration_test/` 里没有出现，见第 5 节 |

功能模块目录共 33 个，每个目录都有页面；页面文件 162 个。

## 2. 未覆盖的 17 条路径

按恢复批次归类，批次顺序与治理记录 I-133 的删除顺序一致。

### 2.1 工具箱与主机工具批

本批 10 条路径已在 I-141 恢复、I-142 接到界面：`/toolbox/clean`、`/toolbox/scan`、`/toolbox/device/update/byconf`、`/toolbox/device/update/host`、`/toolbox/fail2ban/update/byconf`、`/toolbox/ftp/log/search`、`/toolbox/clam/status/update`、`/hosts/ssh/log/clean`、`/hosts/tool/config/set`、`/hosts/tool/supervisor/process/file/get`。界面入口分别是系统清理页、设备按原文保存、Fail2ban 按原文保存、FTP 日志查看、Clam 状态更新、SSH 登录日志清理、Supervisor 进程文件读取。

### 2.2 容器与编排批

本批 8 条路径已在 I-144 恢复客户端与仓库方法：`/containers/compose/pin`、`/containers/daemonjson/update`、`/containers/ipv6option/update`、`/containers/logoption/update`、`/containers/limit`、`/containers/repo/search`、`/containers/repo/status`、`/containers/template/batch`。其中 daemonjson、ipv6option、logoption、limit、repo/search、repo/status 六条已接到 Docker 配置页的高级菜单，compose 固定已接到编排卡片菜单；模版批量的界面入口登记为 T-B32（跨服务器导入）。

### 2.3 通行密钥与认证批

本批 7 条路径在 I-146 归口到会话传输 `lib/core/network/panel_session_client.dart`：通行密钥登录与登记的五个路径本来就在该文件里，I-146 补上登录的 `begin` 与 `finish`，并把 `/core/auth/api/update`、`/core/auth/expired/reset` 一并放进同一传输。`lib/api/v2` 不再重复实现这几条路径。通行密钥登录按钮已接在面板会话登录弹层里，登录方式在服务端开启通行密钥、设备支持且域名关联通过时才显示；剩下两个端点的界面入口登记为 T-B33。

### 2.4 终端、虚拟机与进程批

| 路径 | 模块 |
| --- | --- |
| `/hosts/terminal/container` | Terminal |
| `/hosts/terminal/local` | Terminal |
| `/hosts/terminal/ssh` | Terminal |
| `/process/ws` | Process |
| `/vms/console/ws` | VirtualMachine |
| `/vms/iso/search` | VirtualMachine |

终端与虚拟机的 WebSocket 路径目前由 `lib/features/terminal/models/terminal_runtime_models.dart` 拼接后交给传输层，客户端目录里没有对应方法；补齐时要么在客户端加方法，要么在清单里登记为「由传输层独有」。

### 2.5 告警、计划任务与网站批

| 路径 | 模块 |
| --- | --- |
| `/alert/config/search` | Alert |
| `/core/script/run` | ScriptLibrary |
| `/websites/batch/ssl` | Website |
| `/websites/crosssite` | Website |
| `/websites/exec/composer` | Website |
| `/websites/group/change` | Website |
| `/websites/rewrite/custom` | Website |

### 2.6 数据库与监控批

| 路径 | 模块 |
| --- | --- |
| `/dashboard/current/{}/{}` | Dashboard |
| `/databases/db/list/{}` | Database |
| `/databases/mongodb/search` | Database Mongodb |
| `/databases/pg/search` | Database PostgreSQL |

## 3. 模块分布

| 未覆盖条数 | 模块 |
| --- | --- |
| 5 | Website |
| 3 | Terminal |
| 2 | VirtualMachine |
| 1 | Alert、Dashboard、Database、Database Mongodb、Database PostgreSQL、Process、ScriptLibrary |

## 4. 客户端有、接口定义没有的 80 条

这些路径在客户端里存在，但 swagger 的 810 条路径中没有对应项，处理方向是逐个核对归属，不直接删除：

- `/users/*` 共 13 条：swagger 完全没有 `/users` 分组，用户管理能力目前只在客户端侧；
- `/terminal/*` 旧会话路径若干条，与新的 `/hosts/terminal/*` 并存；
- `/hosts/firewall/*` 若干条，与 `/firewalls/*` 分组重叠；
- AI 的 TensorRT 与 browser 系列路径若干条，接口定义尚未同步；
- 其余为零散旧路径，清单由脚本输出，按批次核对。

## 5. 客户端方法无调用方

共 81 个，按客户端分布：

| 客户端 | 数量 |
| --- | --- |
| `ai_v2.dart` | 29 |
| `setting_v2.dart` | 13 |
| `database_v2.dart` | 9 |
| `file_v2.dart` | 7 |
| `monitor_v2.dart` | 5 |
| `ssl_v2.dart`、`command_v2.dart`、`backup_account_v2.dart` | 各 4 |
| `app_v2.dart` | 2 |
| `ssh_v2.dart`、`host_v2.dart`、`dashboard_v2.dart`、`cronjob_v2.dart` | 各 1 |

这些方法分两类：一类是「补回批次要接回界面的端点方法的集合」，另一类是「接口定义里没有、只存在于客户端的旧方法」。恢复批次完成后这一列应下降到 0；每批完成后重跑脚本核对。

## 6. 与 100% 目标的差距

| 目标 | 当前 | 还差 |
| --- | --- | --- |
| 端点：每条路径有客户端方法 | 793/810 | 17 条 |
| 端点：每个客户端方法有调用方与界面入口 | 81 个方法无调用方 | 81 个 |
| 页面：每个 Dart 页面有一个 widget 用例 | 待统计（页面覆盖脚本在下一轮建） | 未测 |
| 原生页面：每套原生壳每页一个用例 | 待统计 | 未测 |

## 7. 复跑与更新

```bash
dart run test/scripts/report_api_coverage.dart            # 打印清单
dart run test/scripts/report_api_coverage.dart --strict   # 缺口存在时退出码 1，供后续接入门禁
```

每完成一个恢复批次，重跑脚本并把第 2 节与第 5 节的条目删掉；第 1 节的数字随之更新。
