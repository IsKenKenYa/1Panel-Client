# 接口超时策略

> 单一来源：`lib/core/network/api_timeout_policy.dart`
> 记录日期：2026-12-03（迭代 I-33）
> 适用范围：所有基于 Dio 的面板接口调用。

## 默认值

默认超时由 `ApiTimeoutPolicy` 定义，适用于绝大多数增删改查接口。

| 项目 | 值 | 常量 |
| --- | --- | --- |
| 连接超时 | 8 秒 | `ApiTimeoutPolicy.defaultConnect` |
| 接收超时 | 8 秒 | `ApiTimeoutPolicy.defaultReceive` |
| 发送超时 | 8 秒 | `ApiTimeoutPolicy.defaultSend` |

面板常规接口在局域网内通常几十毫秒返回，8 秒足够覆盖慢主机与首次连接；超过这个时间基本可以判定为网络或服务异常。

非 1Panel 面板（DPanel 及后续）通过 `PanelHttpClient` 创建客户端，默认值不同：连接 10 秒、接收 15 秒、发送 10 秒。

WebSocket 与流式响应复用同一组默认常量：`onepanel_websocket_connector` 用 `defaultConnect` 建连，`process_ws_client` 与容器日志流用 `defaultReceive` 作为等待上限。

## 为什么要分类

同一个 8 秒对两类请求都不成立：

- 服务端需要同步执行工作的接口（安装应用、创建虚拟机、生成快照），8 秒内不可能返回。
- 依赖外部网络的接口（图标 CDN、GitHub），响应时间不由面板控制。

把这些差异写在调用处的 `Duration` 字面量里，会出现同一类请求在不同文件写不同数值，改动时无法确认影响范围。`ApiTimeoutPolicy` 按“为什么需要等待”分组，每个常量只描述一种等待原因。

## 分类表

| 常量 | 值 | 等待原因 | 使用处 |
| --- | --- | --- | --- |
| `defaultConnect` / `defaultReceive` / `defaultSend` | 8 秒 | 常规交互接口，等于全局默认值 | `DioClient` |
| `externalPanelConnect` / `externalPanelReceive` / `externalPanelSend` | 10 / 15 / 10 秒 | 非 1Panel 面板单次请求普遍更慢 | `PanelHttpClient` |
| `externalServiceReceive` | 30 秒 | 响应来自面板之外的第三方服务 | 应用图标 302 跳转、GitHub 发行说明 |
| `logQueryReceive` | 30 秒 | 服务端遍历日志文件做匹配 | SSH 登录日志搜索 |
| `aggregateQueryReceive` | 2 分钟 | 服务端内部汇总多个系统状态 | 升级版本列表（`setting_v2`、`update_v2`）、FTP 基础信息、虚拟机环境探测 |
| `asyncTaskSend` / `asyncTaskReceive` | 1 / 5 分钟 | 接口返回 taskID，实际工作在后台执行 | 应用安装、虚拟机创建与快照、模型下载 |
| `diskProbeReceive` | 3 分钟 | 按磁盘与快照数量增长 | 虚拟机详情携带 `checkDisks` |
| `systemStatusReceive` | 40 秒 | 面板侧读取 sshd 等系统服务状态 | SSH 信息查询 |
| `nativeSystemStatusReceive` | 6 分钟 | 原生通道读取同一端点，部分主机需 20 秒以上 | 原生通道读取 SSH 信息 |
| `downloadConnect` / `downloadReceive` | 15 秒 / 10 分钟 | 连接快、传输时间取决于文件大小 | 应用自更新下载、GitHub 发行包下载 |
| `streamingReceive` | 0 | 不设上限，由调用方启停 | 容器日志跟随模式 |

## 已迁移的端点级覆盖

以下位置已改为引用上表常量，数值保持不变。

| 文件 | 端点 | 常量 |
| --- | --- | --- |
| `lib/core/network/dio_client.dart` | 全局默认 | `defaultConnect`、`defaultReceive`、`defaultSend` |
| `lib/core/network/panel_http_client.dart` | 非 1Panel 面板默认 | `externalPanel*` |
| `lib/api/v2/vm_v2.dart` | 虚拟机异步操作默认选项 | `asyncTaskSend`、`asyncTaskReceive` |
| `lib/api/v2/vm_v2.dart` | 环境探测 | `aggregateQueryReceive` |
| `lib/api/v2/vm_v2.dart` | 虚拟机详情 `checkDisks` | `diskProbeReceive` |
| `lib/api/v2/toolbox_v2.dart` | `getFtpBaseInfo` | `aggregateQueryReceive` |
| `lib/api/v2/xpack_model_downloader_v2.dart` | 模型下载与删除 | `asyncTaskSend`、`asyncTaskReceive` |
| `lib/api/v2/container_log_stream_v2.dart` | 容器日志跟随 | `streamingReceive` |
| `lib/core/channel/native_channel_read_operations.dart` | `getSshInfo` | `nativeSystemStatusReceive` |
| `lib/features/app_update/services/app_update_service.dart` | 应用更新下载 | `downloadConnect`、`downloadReceive` |
| `lib/api/github/github_release_api.dart` | GitHub 发行信息与下载 | `downloadConnect`、`externalServiceReceive` |
| `lib/core/network/onepanel_websocket_connector.dart` | WebSocket 建连 | `defaultConnect` |
| `lib/core/network/process_ws_client.dart` | 进程会话等待响应 | `defaultReceive` |
| `lib/api/v2/container_log_stream_v2.dart` | 等待面板返回日志响应 | `defaultReceive` |
| `test/core/network/dio_client_test.dart` | 默认超时断言 | `defaultConnect`、`defaultReceive`、`defaultSend` |

## 待迁移的端点级覆盖

以下位置的超时仍然是字面量。这些文件正在被另一批改动编辑，本轮只记录目标常量，等那些改动提交后再迁移。

| 文件 | 端点 | 目标常量 | 当前字面量 |
| --- | --- | --- | --- |
| `lib/api/v2/app_v2.dart` | `POST /apps/install` | `asyncTaskSend`、`asyncTaskReceive` | 5 分钟 / 1 分钟 |
| `lib/api/v2/app_v2.dart` | `GET /apps/icon/:key` | `externalServiceReceive` | 30 秒 |
| `lib/api/v2/setting_v2.dart` | `getUpgradeReleases` | `aggregateQueryReceive` | 2 分钟 |
| `lib/api/v2/update_v2.dart` | `getUpgradeReleases` | `aggregateQueryReceive` | 2 分钟 |
| `lib/api/v2/ssh_v2.dart` | `POST /hosts/ssh/search` | `systemStatusReceive` | 40 秒 |
| `lib/api/v2/ssh_v2.dart` | `POST /hosts/ssh/log` | `logQueryReceive` | 30 秒 |

## 重试策略

重试由 `lib/core/network/interceptors/retry_interceptor.dart` 统一处理，规则已经与幂等性绑定：

| 条件 | 是否重试 |
| --- | --- |
| 方法与请求体 | 只有 `GET` / `HEAD` 且没有请求体重试 |
| 响应类型 | `ResponseType.stream` 不重试 |
| 次数 | 每个请求最多一次，用 `networkRetried` 标记 |
| 取消 | 已取消的请求不重试 |
| 服务端要求等待 | 带 `Retry-After` 响应头时不重试，把结果交给调用方 |
| 异常类型 | 连接超时、发送超时、接收超时、连接错误；状态码 408、429、500、502、503、504 |

写操作默认不重试。确实需要显式禁用重试的位置用 `RetryInterceptor.disableRetryKey`，目前有防火墙写接口与 1Panel 适配器的 OS 信息读取。

## 新增端点的做法

1. 先确认默认的 8 秒是否够用。
2. 不够用时在分类表里挑一个等待原因相同的常量。
3. 没有合适的分类时，在 `ApiTimeoutPolicy` 追加常量并写明原因，同步更新本文件。
4. 不要在调用处直接写 `Duration` 字面量。

## 尚未纳入的范围

以下超时属于平台通道等待，与 Dio 接口超时属于两类不同的等待，暂不纳入本策略：

- `lib/core/channel/native_channel_harmony_host.dart` 中两处 `Future.timeout(30 秒)`。
- `lib/core/network/session_poller.dart` 的轮询间隔。
