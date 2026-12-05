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
| 客户端路径 | 880 | `lib/` 内所有 `buildApiPath` 与 `primaryPath`/`legacyPath`，含会话传输与终端与进程的传输层，去重 |
| 已覆盖 | 801 | 两边路径集合的交集，覆盖率 98.9% |
| 未覆盖 | 9 | 全部在 `test/scripts/api_coverage_exclusions.txt` 里写明理由，见第 2 节 |
| 客户端有、接口定义没有 | 79 | 见第 4 节 |
| 客户端方法无调用方 | 4 | 全部是契约保留项，登记在 `test/scripts/no_caller_exclusions.txt`，见第 5 节 |

功能模块目录共 33 个，每个目录都有页面；页面文件 167 个。

## 2. 未覆盖的 9 条路径

九条路径都在 `test/scripts/api_coverage_exclusions.txt` 里，理由如下：

| 路径 | 理由 |
| --- | --- |
| `/vms/console/ws` | 控制台是 WebSocket 升级端点，应用用面板网页控制台承载 VNC，不实现 RFB 渲染 |
| `/websites/group/change` | 上游前端全部源码里没有调用方，等产品确认分组改名流程（T-B36） |
| `/settings/description/save` | 上游前端没有调用方，`dto.CommonDescription` 的用途待产品确认；客户端方法已在 I-175 删除 |
| `/settings/search` | 与 `/core/settings/search` 重复的全量设置读取；应用以类型化入口为唯一来源，客户端方法已在 I-177 删除（AD-09） |
| `/websites/ssl/import` | 上游前端没有调用方，证书导入走上传与推送两条链路；客户端方法在 I-180 删除 |
| `/core/settings/ssl/reload` | 上游前端没有调用方，证书更新通过上传与推送完成；客户端方法在 I-180 删除 |
| `/files/chunkdownload` | 上游前端没有调用方，应用下载走系统下载器；客户端方法与分块模型在 I-198 删除（AD-11） |
| `/files/share/check` | 公开分享落地页由浏览器承载，应用内只管理分享链接；客户端方法在 I-198 删除（AD-11） |
| `/websites/ssl/push` | 证书推送只在主节点与企业版功能里出现，社区版没有入口；客户端方法在 I-207 删除 |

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

## 4. 客户端有、接口定义没有的 79 条

这些路径在客户端里存在，但 swagger 的 810 条路径中没有对应项。按来源分四类：

- 旧版本回退路由：`/core/hosts/*`、`/hosts/firewall/*`、`/core/auth/*` 的旧路径，作为 `primaryPath`/`legacyPath` 回退保留，接口定义只收录新版路径；
- 客户端自建能力：会话传输、终端与进程传输层、DPanel 路由，不在 1Panel 接口定义内；
- 接口定义滞后：AI 的 browser 与 TensorRT 系列、应用详情等新能力，上游接口定义尚未同步；
- 待核对零散路径：其余单条路径，按批次核对归属。

逐条路径与所属客户端以 `dart run test/scripts/report_api_coverage.dart` 与审查脚本输出为准，本清单不再手工维护逐条明细。

## 5. 客户端方法无调用方

共 4 个，全部是契约保留项，登记在 `test/scripts/no_caller_exclusions.txt`：

| 客户端 | 方法 | 原因 |
| --- | --- | --- |
| `script_library_v2.dart` | `createScript`、`updateScript` | 上游前端使用，应用内脚本库暂无创建与编辑入口 |
| `auth_v2.dart` | `updateCurrentUser` | 上游前端使用，应用内暂无资料编辑入口 |
| `ai_v2.dart` | `batchInstallAgent` | 上游前端没有调用方，按 AD-13 保留不实现 |

未登记的无调用方方法会让 `report_api_coverage --strict` 失败，见 AD-15。

## 6. 与 100% 目标的差距

| 目标 | 当前 | 还差 |
| --- | --- | --- |
| 端点：每条路径有客户端方法 | 801/810 | 9 条，全部在排除清单 |
| 端点：每个客户端方法有调用方与界面入口 | 4 个契约保留方法 | 0 个未登记 |
| 页面：每个 Dart 页面有一个 widget 用例 | 167/167 | 0 |
| 原生页面：每套原生壳每页一个用例 | 162/162 | 0 |

## 7. 复跑与更新

```bash
dart run test/scripts/report_api_coverage.dart            # 打印清单
dart run test/scripts/report_api_coverage.dart --strict   # 缺口存在时退出码 1，供后续接入门禁
```

每完成一个恢复批次，重跑脚本并把第 2 节与第 5 节的条目删掉；第 1 节的数字随之更新。
