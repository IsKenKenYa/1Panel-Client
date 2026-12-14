# 接口定义未收录路径核对清单

> 记录日期：2026-12-09（I-268 归类，I-269 第一批清理）、2026-12-13（32 条逐条核对与第二批清理）
> 生成方式：`dart run test/scripts/report_api_coverage.dart --not-in-swagger`
> 关联任务：`governance_backlog.md` 的 T-B78

## 计数口径

报告脚本收紧路径来源后，文件系统路径、DPanel 路由、GitHub 发布接口不计入 1Panel 客户端路径。

| 阶段 | 未收录路径 |
| --- | --- |
| I-269 清理后 | 32 |
| 2026-12-13 逐条核对与第二批清理后 | 19 |

核对使用的只读证据：

- 接口定义：`docs/OpenSource/1Panel/core/cmd/server/docs/swagger.json`
- Go 路由：`docs/OpenSource/1Panel/agent/router/`、`docs/OpenSource/1Panel/core/router/`
- 面板转发规则：`docs/OpenSource/1Panel/core/init/router/proxy.go`
- 上游前端调用链：`docs/OpenSource/1Panel/frontend/src/api/modules/`

## 判定口径

| 判定 | 条件 |
| --- | --- |
| 删除 | Go 路由、接口定义与上游前端调用链都没有来源，客户端方法在 `lib/features`、`lib/data/repositories` 中没有调用方 |
| V2 兼容保留 | 接口定义未收录，但 Go 路由或上游前端存在，属于当前版本协议，等待接口定义补注解 |
| 保留（调用方） | 上游缺少来源，客户端方法有生产调用方；按任务约束不修改调用方，缺口写在本清单 |
| 客户端自有协议 | 不经过 1Panel 接口的客户端内部协议（本批 32 条没有此类） |

## 1. 主机 `/core/hosts*`（9 条，判定：删除）

| 路径 | 客户端方法 | 处理 |
| --- | --- | --- |
| `/core/hosts` | `createHost`、`createHostAsset` | 改为 `POST /hosts` |
| `/core/hosts/del` | `deleteHost` | 改为 `POST /hosts/del` |
| `/core/hosts/info` | `getHostById` | 改为 `POST /hosts/info` |
| `/core/hosts/search` | `searchHosts`、`searchHostAssets` | 改为 `POST /hosts/search` |
| `/core/hosts/test/byid/{}` | `testHostById` | 改为 `POST /hosts/test/byid`，主机 ID 放在请求体 |
| `/core/hosts/test/byinfo` | `testHostByInfo`、`testHostAssetByInfo` | 改为 `POST /hosts/test/byinfo` |
| `/core/hosts/tree` | `getHostTree`、`getHostAssetTree` | 改为 `POST /hosts/tree` |
| `/core/hosts/update` | `updateHost`、`updateHostAsset` | 改为 `POST /hosts/update` |
| `/core/hosts/update/group` | `updateHostGroup`、`updateHostAssetGroup` | 改为 `POST /hosts/update/group` |

证据：

- 面板 core 只处理 `/api/v2/core*`，其余路径转发到本地 agent：`core/init/router/proxy.go:138`。
- agent 主机路由只有 `/hosts/*`：`agent/router/ro_host.go:16-24`（`""`、`/info`、`/del`、`/update`、`/update/group`、`/search`、`/tree`、`/test/byinfo`、`/test/byid`）。
- 上游前端主机增删改查调用 `/hosts/*`：`frontend/src/api/modules/terminal.ts:8,11,14,25,38,41,46,49,52`。
- 接口定义收录 `/hosts*`：`swagger.json:18844`（`/hosts`）、`20397`（`/hosts/info`）、`20606`（`/hosts/search`）、`21231`（`/hosts/test/byid`）、`21664`（`/hosts/tree`）、`21744`（`/hosts/update/group`）。
- `/core/hosts` 只有诊断三条：`swagger.json:11374` 起、`core/app/api/v2/runtime_diagnostics.go:16,31,47`。
- 实测：本地测试面板对 `/api/v2/core/hosts/*` 返回 SPA 回退页，客户端抛出 `EndpointNotFoundException` 后回退；改为主路径后 `POST /api/v2/hosts/search`、`/hosts/tree`、`/hosts` 返回 200（2026-12-13 `flutter test test/api_client/host_api_client_test.dart` 输出）。

处理：

- `lib/api/v2/host_v2.dart` 的主机增删改查直接请求 `/hosts/*`；`/hosts/test/byid` 的主机 ID 放在请求体（`agent/app/api/v2/host.go:58-65` 绑定 `dto.OperateByID`）。
- `createHost`、`updateHost`、`testHostByInfo` 三个旧请求模型方法先把 `HostCreate` 转换成上游 DTO 模型（`HostOperate` 与 `HostConnTest`），再委托给对应的 V2 方法，这样请求体字段与 `dto.HostOperate`、`dto.HostConnTest` 的必填项一致。
- 删除只服务于 `/core/hosts*` 的 `_postHostByIdWithFallback` 与主机增删改查回退分支；诊断接口的 core/agent 回退保留，两条路由都在接口定义里（`swagger.json:11374` 与 `/hosts/diagnostics/*`）。
- 六个旧请求模型重载方法（`createHost`、`updateHost`、`searchHosts`、`getHostTree`、`testHostByInfo`、`updateHostGroup`）与主方法共用 `/hosts/*`，Go 路由与上游前端都有来源，按判定口径保留。
- `test/api_client/phase1_api_alignment_test.dart`、`test/api_client/whitelist_endpoints_alignment_test.dart`、`test/api_client/host_api_client_test.dart` 的路径断言与实测探针同步改为 `/hosts/*`。

## 2. 主机防火墙（12 条）

### 2.1 `/hosts/firewall/port`（判定：V2 兼容保留）

- 路由：`agent/router/ro_host.go:28`（`POST /firewall/port` → `UpdatePanelFirewallPort`）。
- 处理器：`agent/app/api/v2/firewall.go:17`，缺 `@Router` 注解，接口定义因此未收录。
- 面板转发：`core/init/router/proxy.go:162` 把 `/api/v2/hosts/firewall/port` 列为仅内部端点，面板 core 不转发该路径。
- 客户端：`operatePort`（`firewall_v2.dart:63`）只在服务层 `loadV2SettingsIfSupported` 返回 null 的旧版分支使用（`lib/core/services/firewall/firewall_service.dart:275`、`:304`）。

判定：V2 兼容保留，等接口定义补注解后自动退出本清单。

### 2.2 其余 11 条（判定：保留（调用方））

| 路径 | 客户端方法 | 生产调用方证据 |
| --- | --- | --- |
| `/hosts/firewall/ip` | `operateIp` | `lib/data/repositories/firewall_repository.dart:219` |
| `/hosts/firewall/batch` | `batchOperate` | `lib/data/repositories/firewall_repository.dart:247` |
| `/hosts/firewall/update/addr` | `updateAddr` | `lib/data/repositories/firewall_repository.dart:233` |
| `/hosts/firewall/update/description` | `updateDescription` | `lib/data/repositories/firewall_repository.dart:240` |
| `/hosts/firewall/update/port` | `updatePort` | `lib/data/repositories/firewall_repository.dart:226` |
| `/hosts/firewall/filter/chain/status` | `loadFilterChainStatus` | `lib/data/repositories/firewall_repository.dart:254` |
| `/hosts/firewall/filter/rule/search` | `searchFilterRules` | `lib/data/repositories/firewall_repository.dart:271` |
| `/hosts/firewall/filter/rule/operate` | `operateFilterRule` | `lib/data/repositories/firewall_repository.dart:290` |
| `/hosts/firewall/filter/rule/batch` | `batchOperateFilterRules` | `lib/data/repositories/firewall_repository.dart:297` |
| `/hosts/firewall/forward` | `operateForwardRules` | `lib/data/repositories/firewall_repository.dart:304` |
| `/hosts/firewall/search` | `searchFirewallRules` | `lib/data/repositories/firewall_repository.dart:157` |

证据缺口：

- 当前 agent 路由的防火墙清单没有这些路径：`agent/router/ro_host.go:26-54` 只有 `/firewall/port`、`/firewall/operate`、`/firewall/filter/operate`、`/firewall/rules/*`、`/firewall/forward/*`、`/firewall/settings/*`、`/firewall/docker/*`、`/firewall/family/operate`。
- 上游前端 `frontend/src/api/modules/firewall.ts` 全部调用统一规则接口，没有这 11 条（`firewall.ts:16-45`）。
- 服务层在 `loadV2SettingsIfSupported` 返回 null 时进入这些分支：`lib/core/services/firewall/firewall_service.dart:275`、`:304`（V2 分支在 `:342`）。这些方法属于 V2 早期版本回退，当前镜像无法证明旧版 V2 服务端提供过这些路由，需要保留调用方确认支持范围后再处理。

## 3. 智能体（3 条，判定：保留（调用方））

| 路径 | 客户端方法 | 生产调用方证据 |
| --- | --- | --- |
| `/ai/agents/browser/get` | `getAgentBrowserConfig` | `lib/core/channel/native_channel_harmony_compute.dart:170` |
| `/ai/agents/browser/update` | `updateAgentBrowserConfig` | `lib/core/channel/native_channel_harmony_compute.dart:189` |
| `/ai/ollama/model/sync` | `syncOllamaModels` | `lib/data/repositories/ai_repository.dart:214`、`lib/features/ai/ai_service.dart:56` |

证据缺口：

- `agent/router/ro_ai.go` 没有 browser 路由，`agent/app/api/v2` 没有 Browser 处理器；接口定义没有这两条。
- Ollama 同步的上游路径是 `/ai/ollama/account/sync`（`agent/router/ro_ai.go:21`、`agent/app/api/v2/ai.go:101`、`frontend/src/api/modules/ai.ts:23`），请求体是 `dto.OllamaModelAccountSync`，与客户端 `OllamaModelDropList` 返回结构不同，不能直接替换路径。
- 两条浏览器配置接口与 Ollama 同步的语义都需要产品确认后改造或删除，本次按任务约束保留并标明缺口。

## 4. 网站 SSL（4 条，判定：删除）

| 路径 | 客户端方法 | 处理 |
| --- | --- | --- |
| `/websites/ssl/options` | `getSSLOptions` | 删除方法与对应用例组 |
| `/websites/ssl/validate` | `validateSSLConfig` | 删除方法与对应用例组 |
| `/websites/ssl/auto-renew` | `autoRenewSSL` | 删除方法与对应用例组 |
| `/websites/ssl/application/{}/status` | `getSSLApplicationStatus` | 删除方法与对应用例组 |

证据：

- `agent/router/ro_website_ssl.go:15-29` 的 SSL 路由没有这四条。
- 接口定义的 SSL 路径共 14 条（`/websites/ssl`、`/:id`、`/del`、`/download`、`/import`、`/list`、`/obtain`、`/push`、`/resolve`、`/search`、`/update`、`/upload`、`/upload/file`、`/website/:websiteId`），不含这四条。
- 上游前端没有调用这四条。
- 客户端方法在 `lib/features`、`lib/data/repositories` 没有调用方，只有 `test/api_client/ssl_v2_api_test.dart` 中直接验证这些方法的用例组，方法删除后这些用例失效，随方法一并删除。

## 5. 工具箱清理（3 条，判定：保留（调用方））

| 路径 | 客户端方法 | 生产调用方证据 |
| --- | --- | --- |
| `/toolbox/clean/data` | `getCleanData` | `lib/features/toolbox/services/toolbox_system_service.dart:27`、`lib/data/repositories/toolbox_repository.dart:314` |
| `/toolbox/clean/tree` | `getCleanTree` | `lib/features/toolbox/services/toolbox_system_service.dart:28`、`lib/data/repositories/toolbox_repository.dart:319` |
| `/toolbox/clean/log` | `getCleanLogs` | `lib/features/toolbox/services/toolbox_system_service.dart:29,39`、`lib/data/repositories/toolbox_repository.dart:324` |

证据缺口：

- 上游只有 `/toolbox/scan` 与 `/toolbox/clean`：`agent/router/ro_toolbox.go:25-26`、`agent/app/api/v2/device.go:226,239`、`frontend/src/api/modules/toolbox.ts:41,44`。
- 接口定义只有 `/toolbox/clean` 与 `/toolbox/scan`，扫描结果由 `/toolbox/scan` 的 `dto.CleanData` 树承载，没有独立的清理数据、树与日志接口。
- 清理页的数据来源需要按 `/toolbox/scan` 的返回结构改造，改造涉及服务层与页面，超出本次只改 API 与模型的范围，保留并标明缺口。

## 6. 分片上传停止（1 条，判定：V2 兼容保留）

- Go 路由：`agent/router/ro_file.go:42`（`POST /files/chunkupload/stop`）。
- 处理器：`agent/app/api/v2/file.go:1408-1409`（`StopChunkUpload`）。
- 上游前端：`frontend/src/api/modules/files.ts:144`。
- 客户端调用方：`lib/core/services/files/file_transfer_service.dart:396`。

判定：接口定义滞后，保留。

## 判定汇总

| 判定 | 条数 | 路径数变化 |
| --- | --- | --- |
| 删除 | 13 | 未收录从 32 降到 19 |
| V2 兼容保留 | 2 | 等接口定义补注解 |
| 保留（调用方） | 17 | 缺口已登记 |

## 已删除

| 迭代 | 内容 | 条数 |
| --- | --- | --- |
| I-269 | 删除 `terminal_v2.dart`、终端模型、客户端工厂与测试；终端 REST 会话在 1Panel 源码与接口定义中不存在 | 21 |
| I-269 | 删除容器命令创建、数据库更新、系统设置重置、认证演示、安全状态、系统语言、飞书专用配对七组方法与模型 | 7 |
| 2026-12-13 | 删除主机 `/core/hosts*` 九条自造主路径，主机增删改查改为上游文档化的 `/hosts/*`；删除失效的主机回退机件 | 9 |
| 2026-12-13 | 删除 `ssl_v2.dart` 的 `getSSLOptions`、`validateSSLConfig`、`autoRenewSSL`、`getSSLApplicationStatus` 与 `ssl_v2_api_test.dart` 的四个用例组 | 4 |

## 处理顺序

| 顺序 | 内容 | 前置 |
| --- | --- | --- |
| 1 | 智能体 browser 两条与 Ollama 同步：产品确认后改造或删除 | 产品确认 |
| 2 | 工具箱清理三条：按 `/toolbox/scan` 返回结构改造清理页数据来源 | 服务层与页面改动窗口 |
| 3 | 防火墙 11 条：确认旧版 V2 服务端支持范围后删除或登记 | 支持范围确认 |
| 4 | `/hosts/firewall/port` 与 `/files/chunkupload/stop`：接口定义补注解后自动退出清单 | 上游接口定义更新 |

## 复跑

```bash
dart run test/scripts/report_api_coverage.dart --not-in-swagger
```

2026-12-13 复跑结果：未收录 19 条（智能体 3、分片上传停止 1、防火墙 12、工具箱清理 3）；客户端路径 820 条；未覆盖 9 条全部在 `test/scripts/api_coverage_exclusions.txt`；`--strict` 退出 0。
