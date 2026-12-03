# 信封解包清单

> 记录日期：2026-12-03（迭代 I-53）
> 守卫：`test/scripts/check_envelope_unwrapping.dart`，基线 `test/scripts/envelope_unwrapping_baseline.txt`
> 复现命令：`dart run test/scripts/check_envelope_unwrapping.dart`

## 唯一入口

服务端统一返回 `{code, message, data}`；路由不存在时还会返回 HTTP 200 的 HTML 回退页。信封规则的权威实现在两个文件里，分工明确：

| 文件 | 职责 |
| --- | --- |
| `lib/core/network/api_envelope.dart` | 业务码、`message`、`data` 解包、HTML 回退页识别 |
| `lib/api/v2/api_response_parser.dart` | 在信封之上做类型转换：`asMap`、`asList`、`asPrimitive`、`extractData`、`extractPageData` 等 |

`ApiResponseParser.unwrap` 直接委托 `ApiEnvelope.unwrap`，没有第二份实现。客户端方法里再写 `response.data?['data']` 或 `response.data as Map` 会把信封规则复制到每个方法，改一处信封规则要改几十个文件。

## 判定口径

守卫只统计两种写法，两者都只针对 HTTP 响应载荷：

1. `response.data?['data']` 及其变体（含 `?.` 与 `!` 的组合）；
2. `response.data as Map<...>`、`response.data as List<...>`。

列表元素的类型断言（例如 `(dynamic item) => X.fromJson(item as Map<String, dynamic>)`）不算手工解信封，因此不计入。

## 本轮迁移结果

| 文件 | 迁移处数 | 迁移后剩余 |
| --- | --- | --- |
| `runtime_v2.dart` | 14 | 0 |
| `logs_v2.dart` | 7 | 0 |
| `compose_v2.dart` | 3 | 0 |
| `task_log_v2.dart` | 3 | 0 |
| `host_tool_v2.dart` | 5 | 0 |
| `process_v2.dart` | 2 | 0 |
| `script_library_v2.dart` | 2 | 0 |
| `disk_management_v2.dart` | 5 | 0 |
| `container_v2.dart` | 9 | 0 |
| `firewall_v2.dart` | 4 | 0 |
| `system_group_v2.dart` | 1 | 0 |

合计迁移 54 处（I-53 的 37 处加 I-54 的 17 处），手工解信封总量从 88 处降到 40 处。`alert_v2`、`xpack_model_downloader_v2`、`website_v2`、`toolbox_v2`、`host_v2`、`vm_v2`、`database_v2` 原本已经走统一入口，未改。

迁移时按语义分成三类写法：

| 原写法 | 替换后 | 依据 |
| --- | --- | --- |
| `response.data?['data'] as Map<String, dynamic>? ?? const {}` | `ApiResponseParser.asMap(response.data)` | 缺失时同样返回空 map |
| 先取信封再判断是否为 map、否则回退整份载荷 | `ApiResponseParser.asMap(response.data, fallbackToRootMap: true)` | 保留根 map 回退 |
| 载荷可能是 Map 也可能是 String 或 List 的多态取值 | `ApiResponseParser.unwrap(response.data)` | `asMap` 会强制单一类型，多态场景用 `unwrap` |

## 剩余存量

| 文件 | 处数 | 状态 |
| --- | --- | --- |
| `backup_account_v2.dart` | 11 | 有在途改动 |
| `command_v2.dart` | 8 | 有在途改动 |
| `cronjob_v2.dart` | 6 | 有在途改动 |
| `ssh_v2.dart` | 6 | 有在途改动 |
| `file_v2.dart` | 3 | 有在途改动 |
| `ssl_v2.dart` | 2 | 有在途改动 |
| `monitor_v2.dart` | 2 | 有在途改动 |
| `docker_v2.dart` | 1 | 有在途改动 |

八个文件全部有在途改动，手工解信封总量 39 处。`task_log_v2` 的最后一处在 I-55 处理完毕，该文件已清零。

## 两个不纳入统一入口的实现

I-53 与 I-54 核对后确认，下面两处看起来像「又一套解包」的地方，实际职责不同，保留：

| 位置 | 实际职责 | 依据 |
| --- | --- | --- |
| `lib/core/network/panel_session_client.dart` 的 `_unwrapEnvelope` | 在 `ApiEnvelope` 之上加会话通道的错误策略：HTML 回退页抛 404、业务码非 200 抛 `PanelSessionException`、错误键转成用户可读文案 | 业务码、`message`、`data` 都调用 `ApiEnvelope`，没有第二份解包逻辑 |
| `lib/data/panels/dpanel_adapter.dart` 的 `_unwrapPayload` | DPanel 自己的响应格式：错误放在 `error` 与 `message` 字段，`code` 允许 0 与 200，`accessToken` 有独立语义 | 这是另一个面板的协议，与 1Panel 信封属于两份不同的定义 |

## 一个行为差异

`asMap` 在信封完全没有 `data` 键时返回整份信封 map，而原写法 `response.data?['data'] as Map? ?? const {}` 返回空 map。1Panel 的正常响应都带 `data`，该差异只在异常响应上出现，`fallbackToRootMap` 正是为这类端点准备的开关。迁移时凡是原本有根 map 回退的写法都显式传了 `fallbackToRootMap: true`。

## 守卫

`check_envelope_unwrapping.dart` 比对基线，新增手工解信封直接失败并打印文件与数量；数量下降时提示下调基线。已接入 CI 架构守卫与本地 `unit` 门禁。
