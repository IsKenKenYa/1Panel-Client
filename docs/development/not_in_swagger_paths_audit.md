# 接口定义未收录路径核对清单

> 记录日期：2026-12-09（I-268 归类，I-269 第一批清理）、2026-12-13（32 条逐条核对与第二批清理）、2026-12-15（E-119 按 1Panel 源码与历史核对，19 条归到 13 条并全部登记）
> 生成方式：`dart run test/scripts/report_api_coverage.dart --not-in-swagger`
> 登记文件：`test/scripts/not_in_swagger_paths.txt`

## 计数口径

报告脚本收紧路径来源后，文件系统路径、DPanel 路由与 GitHub 发布接口不计入 1Panel 客户端路径。

| 阶段 | 未收录路径 | 待核对 |
| --- | --- | --- |
| I-269 清理后 | 32 | 32 |
| 2026-12-13 逐条核对与第二批清理后 | 19 | 19 |
| E-119 按 1Panel 当前源码与历史核对后 | 13 | 0 |

核对使用的只读证据：

- 接口定义：`docs/OpenSource/1Panel/core/cmd/server/docs/swagger.json`（v2.5.1，`806de6307`）
- Go 路由：`docs/OpenSource/1Panel/agent/router/`、`docs/OpenSource/1Panel/core/router/`
- Go 处理器：`docs/OpenSource/1Panel/agent/app/api/v2/`
- 面板转发规则：`docs/OpenSource/1Panel/core/init/router/proxy.go`
- 上游前端调用链：`docs/OpenSource/1Panel/frontend/src/api/modules/`
- 上游历史提交：`docs/OpenSource/1Panel/.git` 的 `git log -S` 查询；另用 `gh api` 核对 1Panel `dev-v2` 最新路由文件

## 判定口径

| 归类 | 条件 | 处理 |
| --- | --- | --- |
| `current-1panel` | 当前 1Panel 有 Go 路由，但处理器缺 `@Router` 注解导致接口定义未收录 | 保留客户端方法；在 `not_in_swagger_paths.txt` 登记路由证据，并补校验用例 |
| `legacy-1panel` | 旧版 1Panel 有该路由，现版本已重建并改走新路径 | 保留旧版回退分支；登记历史提交与新路径映射，说明仅旧版回退使用 |
| 删除或改走新路径 | 1Panel 当前与历史都没有该路径，或上游已移除并给出等价接口 | 删除客户端方法、模型与假端点；改走当前 1Panel 接口 |

## 1. 当前 1Panel 证实、接口定义缺注解（2 条，`current-1panel`）

| 路径 | 客户端方法 | 1Panel 证据 | 客户端处理 |
| --- | --- | --- | --- |
| `/files/chunkupload/stop` | `stopChunkUpload` | `agent/router/ro_file.go:42`；`agent/app/api/v2/file.go` 的 `StopChunkUpload`（请求体 `{key}`）；`frontend/src/api/modules/files.ts:144` | 路径与请求体已一致；补充校验用例 |
| `/hosts/firewall/port` | `operatePort` | `agent/router/ro_host.go:29`；`agent/app/api/v2/firewall.go` 的 `UpdatePanelFirewallPort`（请求体 `{oldPort, newPort}`）；`core/init/router/proxy.go` 的 `isInternalOnlyAgentEndpoint` 只允许内部转发 | 客户端只在旧版设置探测失败时回退使用；补充校验用例，并记录内部端点限制 |

## 2. 旧版 1Panel 证实、现版本已重建（11 条，`legacy-1panel`）

1Panel 在 `791523012`（`refactor: rebuild firewall management (#13628)`，2026-08-24）之前提供下列防火墙 V2 路由；现版本改走 `/hosts/firewall/rules/*`、`/hosts/firewall/filter/operate`、`/hosts/firewall/forward/*` 等新路径。客户端主路径已使用新接口，旧路径只在 `loadV2SettingsIfSupported` 返回 null 的旧版 V2 回退分支使用。

| 路径 | 客户端方法 | 现版本对应接口 |
| --- | --- | --- |
| `/hosts/firewall/ip` | `operateIp` | `/hosts/firewall/rules` 与 `/hosts/firewall/rules/update` |
| `/hosts/firewall/batch` | `batchOperate` | `/hosts/firewall/rules/delete` 与批量规则接口 |
| `/hosts/firewall/update/addr` | `updateAddr` | `/hosts/firewall/rules/update` |
| `/hosts/firewall/update/description` | `updateDescription` | `/hosts/firewall/rules/update` |
| `/hosts/firewall/update/port` | `updatePort` | `/hosts/firewall/rules/update` |
| `/hosts/firewall/filter/chain/status` | `loadFilterChainStatus` | `/hosts/firewall/base`、`/hosts/firewall/filter/operate` 与 `/hosts/firewall/rules/backups` |
| `/hosts/firewall/filter/rule/search` | `searchFilterRules` | `/hosts/firewall/rules/search` |
| `/hosts/firewall/filter/rule/operate` | `operateFilterRule` | `/hosts/firewall/filter/operate` 与 `/hosts/firewall/rules/*` |
| `/hosts/firewall/filter/rule/batch` | `batchOperateFilterRules` | `/hosts/firewall/rules/delete` 与 `/hosts/firewall/rules/reorder` |
| `/hosts/firewall/forward` | `operateForwardRules` | `/hosts/firewall/forward/base`、`/search`、`/operate` 与 `/enable` |
| `/hosts/firewall/search` | `searchFirewallRules` | `/hosts/firewall/rules/search` |

## 3. E-119 已改走当前 1Panel 接口（6 条）

| 路径 | 1Panel 核对结论 | 客户端更新 |
| --- | --- | --- |
| `/ai/agents/browser/get`、`/ai/agents/browser/update` | 1Panel 在 `f0f2087f5`（#11958）加入、`869ee7502`（#12162）扩展，随后移除；当前 `browserEnabled` 由 `/ai/agents/other/get` 与 `/ai/agents/other/update` 承载 | 删除浏览器专用方法与模型；Harmony 通道 `getNativeAgentSettings` 从其他配置读取 `browser.enabled`，`saveNativeAgentBrowser` 读取现有其他配置后复用 `updateOtherConfig` |
| `/ai/ollama/model/sync` | 1Panel 在 `5346d5f58`（#14211，2026-10-27）移除；当前只有 `/ai/ollama/model/search` 与 `/ai/ollama/account/sync` | 删除假端点与 `OllamaModelDropList`；同步按钮改为重新请求 `/ai/ollama/model/search`，原生通道 `syncOllamaModelsNative` 同步改用搜索接口 |
| `/toolbox/clean/data`、`/toolbox/clean/tree`、`/toolbox/clean/log` | 1Panel 当前与历史只有 `/toolbox/scan` 与 `/toolbox/clean` | 清理页改用 `/toolbox/scan` 返回的六类 `CleanData`/`CleanTree`，清理提交 `[]Clean{treeType, name, size}`；移除清理历史与旧模型 |

## 4. 更早删除的路径（13 条）

| 迭代 | 内容 | 条数 |
| --- | --- | --- |
| I-269 | 删除 `terminal_v2.dart`、终端模型、客户端工厂与测试；终端 REST 会话在 1Panel 源码与接口定义中不存在 | 21 |
| I-269 | 删除容器命令创建、数据库更新、系统设置重置、认证演示、安全状态、系统语言、飞书专用配对七组方法与模型 | 7 |
| 2026-12-13 | 删除主机 `/core/hosts*` 九条自造主路径，主机增删改查改为上游文档化的 `/hosts/*`；删除失效的主机回退机件 | 9 |
| 2026-12-13 | 删除 `ssl_v2.dart` 的 `getSSLOptions`、`validateSSLConfig`、`autoRenewSSL`、`getSSLApplicationStatus` 与 `ssl_v2_api_test.dart` 的四个用例组 | 4 |

## 5. 登记与门禁

- 13 条未收录路径全部登记在 `test/scripts/not_in_swagger_paths.txt`，每行写路径、归类与依据。
- `report_api_coverage --strict` 对未登记的客户端多余路径与失效登记都会失败，防止新的假端点进入客户端。
- 归类为 `current-1panel` 的 2 条由 `test/api_client/whitelist_endpoints_alignment_test.dart` 的路径与请求体用例覆盖；`legacy-1panel` 的 11 条继续由防火墙回退分支用例覆盖。

## 复跑

```bash
dart run test/scripts/report_api_coverage.dart --not-in-swagger --strict
```

2026-12-15 复跑结果：客户端路径 814 条；覆盖率 801/810；未覆盖 9 条全部在 `api_coverage_exclusions.txt`；客户端有、接口定义没有 13 条，已归类 13 条、待核对 0 条；无调用方方法 3 个，全部为已登记保留方法。
