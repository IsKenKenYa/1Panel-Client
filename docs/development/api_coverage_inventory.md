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
| 客户端路径 | 896 | `lib/` 内所有 `buildApiPath` 与 `primaryPath`/`legacyPath`，含会话传输与终端与进程的传输层，去重 |
| 已覆盖 | 804 | 两边路径集合的交集，覆盖率 99.3% |
| 未覆盖 | 6 | 全部在 `test/scripts/api_coverage_exclusions.txt` 里写明理由，见第 2 节 |
| 客户端有、接口定义没有 | 92 | 见第 4 节 |
| 客户端方法无调用方 | 15 | 方法名在 `lib/`（去掉 `lib/api/v2`）、`test/`、`integration_test/` 里没有出现，客户端内部互相调用也算有调用方，见第 5 节 |

功能模块目录共 33 个，每个目录都有页面；页面文件 162 个。

## 2. 未覆盖的 3 条路径

三条路径都在 `test/scripts/api_coverage_exclusions.txt` 里，理由如下：

| 路径 | 理由 |
| --- | --- |
| `/vms/console/ws` | 控制台是 WebSocket 升级端点，应用用面板网页控制台承载 VNC，不实现 RFB 渲染 |
| `/websites/group/change` | 上游前端全部源码里没有调用方，等产品确认分组改名流程（T-B36） |
| `/settings/description/save` | 上游前端没有调用方，`dto.CommonDescription` 的用途待产品确认；客户端方法已在 I-175 删除 |
| `/settings/search` | 与 `/core/settings/search` 重复的全量设置读取；应用以类型化入口为唯一来源，客户端方法已在 I-177 删除（AD-09） |
| `/websites/ssl/import` | 上游前端没有调用方，证书导入走上传与推送两条链路；客户端方法在 I-180 删除 |
| `/core/settings/ssl/reload` | 上游前端没有调用方，证书更新通过上传与推送完成；客户端方法在 I-180 删除 |

下面是已恢复批次的记录，保留作交叉核对。

### 2.1 工具箱与主机工具批

本批 7 条路径已在 I-141 恢复、I-142 接到界面：`/toolbox/clean`、`/toolbox/scan`、`/toolbox/device/update/byconf`、`/toolbox/device/update/host`、`/toolbox/fail2ban/update/byconf`、`/toolbox/ftp/log/search`、`/toolbox/clam/status/update`、`/hosts/ssh/log/clean`、`/hosts/tool/config/set`、`/hosts/tool/supervisor/process/file/get`。界面入口分别是系统清理页、设备按原文保存、Fail2ban 按原文保存、FTP 日志查看、Clam 状态更新、SSH 登录日志清理、Supervisor 进程文件读取。

### 2.2 容器与编排批

本批 8 条路径已在 I-144 恢复客户端与仓库方法：`/containers/compose/pin`、`/containers/daemonjson/update`、`/containers/ipv6option/update`、`/containers/logoption/update`、`/containers/limit`、`/containers/repo/search`、`/containers/repo/status`、`/containers/template/batch`。其中 daemonjson、ipv6option、logoption、limit、repo/search、repo/status 六条已接到 Docker 配置页的高级菜单，compose 固定已接到编排卡片菜单；模版批量的界面入口登记为 T-B32（跨服务器导入）。

### 2.3 通行密钥与认证批

本批 7 条路径在 I-146 归口到会话传输 `lib/core/network/panel_session_client.dart`：通行密钥登录与登记的五个路径本来就在该文件里，I-146 补上登录的 `begin` 与 `finish`，并把 `/core/auth/api/update`、`/core/auth/expired/reset` 一并放进同一传输。`lib/api/v2` 不再重复实现这几条路径。通行密钥登录按钮已接在面板会话登录弹层里，登录方式在服务端开启通行密钥、设备支持且域名关联通过时才显示；剩下两个端点的界面入口登记为 T-B33。

### 2.4 终端、虚拟机与进程批

本批三条终端路径与 `/process/ws` 由传输层直接拼接，I-147 把覆盖脚本的扫描范围扩到整个 `lib/`，这四条按实现位置计入覆盖。`/vms/iso/search` 在 I-147 补了客户端、服务与 ISO 分区搜索框。`/vms/console/ws` 登记为不建客户端：应用用面板自身的网页控制台承载 VNC，不实现 RFB 渲染，这条路径没有客户端方法属于确定做法。

### 2.5 告警与网站批

`/websites/rewrite/custom` 在 I-149 接入伪静态配置页（保存为自定义伪静态、删除自定义伪静态，名称列表走同一条路径的读取），`/websites/crosssite` 在 I-150 接入站点配置页的防跨站攻击开关，`/websites/exec/composer` 在 I-151 接入站点配置页的 Composer 执行入口，`/websites/batch/ssl` 在 I-152 接入网站列表的批量操作，`/alert/config/search` 在 I-153 接入通知渠道分页列表。剩余 2 条都是按确定做法不建客户端：`/websites/group/change` 在 I-151 核对上游前端后确认没有任何调用方（T-B36 等产品确认分组改名流程），`/vms/console/ws` 用面板网页控制台承载。

### 2.6 数据库与监控批

本批 4 条在 I-148 复核后已全部覆盖：客户端用辅助函数传路径，且模板字符串里带插值表达式，覆盖脚本此前没有识别这类写法，复核后计入覆盖，代码本身无需改动。

## 3. 模块分布

| 未覆盖条数 | 模块 |
| --- | --- |
| 1 | Website |
| 1 | VirtualMachine |

虚拟机的 1 条是 `/vms/console/ws`，按第 2.4 节的确定做法不建客户端；网站的 1 条是 `/websites/group/change`，上游前端没有调用方，等 T-B36 的产品确认。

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
| 端点：每条路径有客户端方法 | 804/810 | 6 条，全部在排除清单 |
| 端点：每个客户端方法有调用方与界面入口 | 15 个方法无调用方 | 15 个 |
| 页面：每个 Dart 页面有一个 widget 用例 | 163/163 | 0 |
| 原生页面：每套原生壳每页一个用例 | 162/162 | 0 |

## 7. 复跑与更新

```bash
dart run test/scripts/report_api_coverage.dart            # 打印清单
dart run test/scripts/report_api_coverage.dart --strict   # 缺口存在时退出码 1，供后续接入门禁
```

每完成一个恢复批次，重跑脚本并把第 2 节与第 5 节的条目删掉；第 1 节的数字随之更新。
