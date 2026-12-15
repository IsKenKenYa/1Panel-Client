# 同名类型清单

> 记录日期：2026-12-03（迭代 I-47，I-48 删除 4 组）
> 守卫：`test/scripts/check_duplicate_types.dart`，基线 `test/scripts/duplicate_type_baseline.txt`
> 复现命令：`dart run test/scripts/check_duplicate_types.dart`

## 统计口径

扫描 `lib/` 下所有非生成代码（排除 `*.g.dart`、`*.freezed.dart`），统计公开的顶层
`class`、`enum`、`mixin`、`typedef` 声明。同一名字出现在两个及以上文件即计入，
以下划线开头的文件私有类型不计入。

当前结果：**0 个名字、0 处定义**（I-47 时为 17 个名字、34 处定义；I-48 删除了
`ContainerComposeLogSearch`、`FileType`、`SSLCertificateInfo`、`SecurityConfig` 四组；
I-49 删除了 `LogLevel` 与 `SSLApply` 各一份无人使用的副本；I-223 删除公共模型里的
`GroupCreate`、`GroupSearch`、`GroupUpdate`，监控客户端里的 `MonitorSetting`，设置客户端的
`SettingUpdate`，应用模型里的 `PageResult`；I-224 删除公共模型里的 `RecordSearch`、
`CommonBackup`、`CommonRecover` 与设置模型里无人使用的 `SystemInfo`，并把数据库备份记录搜索
改名为 `DatabaseRecordSearch`，同名类型清零）。另有 5 个条件导入对与
4 个文件私有类型，分别处理见后两节。

## 判定分类

| 分类 | 含义 | 处理方式 |
| --- | --- | --- |
| **同概念重复** | 两个定义描述同一份数据结构，字段略有出入 | 保留字段更完整、调用方更多的定义，删除另一份并迁移调用方 |
| **异概念同名** | 两个定义语义不同却被取了同一个名字 | 改名，让名字反映各自语义 |
| **无调用方定义** | 两个定义都没有外部调用方，只在各自文件内部使用 | 先确认业务是否需要，再决定合并或删除 |
| **条件导入** | stub 与 web 实现共用同一类型名 | 保留，属于设计如此 |
| **文件私有** | 以下划线开头的私有类型 | 保留，作用域仅限文件 |

## 逐条清单

「外部调用方」指除定义文件本身以外，import 该文件并使用该类型的文件数（已处理 `as` 前缀）。

| 类型名 | 定义位置 A | A 外部调用方 | 定义位置 B | B 外部调用方 | 判定 |
| --- | --- | --- | --- | --- | --- |
| `CommonBackup` | `data/models/common_models.dart` | 1 | `data/models/backup_account_models.dart` | 1 | 同概念重复，字段不同 |
| `CommonRecover` | `data/models/common_models.dart` | 1 | `data/models/backup_account_models.dart` | 1 | 同概念重复，B 继承自己的 `CommonBackup` |
| `RecordSearch` | `data/models/common_models.dart` | 2 | `data/models/backup_account_models.dart` | 1 | 异概念同名，A 是分页搜索基类 |
| `ContainerComposeLogSearch` | `data/models/docker_models.dart` | 0 | `data/models/container_extension_models.dart` | 0 | 已处理（I-48）：两处均无调用方，已全部删除 |
| `ContainerStats` | `data/models/container_models.dart` | 6 | `features/containers/containers_provider.dart` | 2 | 已处理（I-74）：异概念同名，A 是单容器指标，B 是汇总卡片数据；B 改名为 `ContainersOverviewStats`，两个页签不再需要 `hide ContainerStats` |
| `FileType` | `data/models/file/file_create.dart` | 0 | `features/files/file_preview_page.dart` | 0 | 已处理（I-48）：数据层枚举删除，页面里的 `typedef` 别名改用 `PreviewFileType` |
| `GroupCreate` | `data/models/common_models.dart` | 1 | `data/models/system_group_models.dart` | 2 | 同概念重复，字段完全一致 |
| `GroupSearch` | `data/models/common_models.dart` | 1 | `data/models/system_group_models.dart` | 2 | 同概念重复 |
| `GroupUpdate` | `data/models/common_models.dart` | 1 | `data/models/system_group_models.dart` | 2 | 同概念重复 |
| `LogLevel` | `data/models/logs_models.dart` | 0 | `shared/widgets/log_viewer/log_parser.dart` | 0 | 已处理（I-49）：数据层那份删除，日志查看器那份保留（文件内大量使用） |
| `MonitorSetting` | `data/models/monitoring_runtime_models.dart` | 4 | `api/v2/monitor_v2.dart` | 0 | 同概念重复，B 无外部调用方 |
| `PageResult` | `data/models/common_models.dart` | 64 | `data/models/app_models.dart` | 2 | 同概念重复，A 带 `Equatable` |
| `SSLApply` | `data/models/ssl_detail_models.dart` | 0 | `data/models/website_models.dart` | 0 | 已处理（I-49）一半：`website_models.dart` 那份删除；`ssl_detail_models.dart` 有在途改动，另一份等该文件提交后再删 |
| `SSLCertificateInfo` | `data/models/ssl_models.dart` | 0 | `data/models/website_aux_models.dart` | 0 | 已处理（I-48）：两处均无调用方，已全部删除 |
| `SecurityConfig` | `data/models/monitoring_models.dart` | 0 | `data/models/security_models.dart` | 0 | 已处理（I-48）：两处均无调用方，已全部删除 |
| `SettingUpdate` | `data/models/setting_models.dart` | 3 | `api/v2/setting_v2.dart` | 1 | 同概念重复，B 是接口内的私有请求体 |
| `SystemInfo` | `data/models/common_models.dart` | 4 | `data/models/setting_models.dart` | 1 | 异概念同名，A 是主机信息，B 是面板构建信息 |

## 条件导入与文件私有类型

以下同名不算问题，未纳入基线：

| 名字 | 位置 | 原因 |
| --- | --- | --- |
| `BrowserDocumentService` | `core/platform/services/browser/` 的 stub 与 web | 条件导入 |
| `BrowserFileOperations` | 同上 | 条件导入 |
| `BrowserLogStore` | `core/services/logger/web/` 的 stub 与 web | 条件导入 |
| `BrowserPasswordAutofill` | `core/platform/services/browser/` 的 stub 与 web | 条件导入 |
| `BrowserVault` | `core/storage/browser/` 的 stub 与 web | 条件导入 |
| `_InfoRow`、`_InfoTab`、`_LoadingBody`、`_StatItem` | 各页面与组件内 | 文件私有 |

## 处理顺序

按「改动面小、调用方都干净」排序：

| 批次 | 范围 | 前置条件 | 状态 |
| --- | --- | --- | --- |
| 第一批 | 删除 `ContainerComposeLogSearch`、`FileType`、`SSLCertificateInfo`、`SecurityConfig` 四组无调用方定义 | 无需等待 | 已完成（I-48） |
| 第二批 | `MonitorSetting` 删除 `api/v2/monitor_v2.dart` 内的无调用方定义 | `monitor_v2.dart` 在途改动提交 | 等待 |
| 第三批 | `GroupCreate`、`GroupSearch`、`GroupUpdate` 合并到 `system_group_models.dart` | `common_models.dart` 在途改动提交 | 等待 |
| 第四批 | `PageResult` 合并到 `common_models.dart` | `app_models.dart` 与 `app_v2.dart` 在途改动提交 | 等待 |
| 第五批 | `ContainerStats` 重命名为 `ContainersOverviewStats` | 无需等待 | 已完成（I-74） |
| 第六批 | `SSLApply` 在 `ssl_detail_models.dart` 里的另一份删除 | 该文件在途改动提交 | 等待 |

## 守卫

`check_duplicate_types.dart` 比对基线，新增同名类型直接失败并列出定义位置；定义数量下降时提示下调基线。已接入 CI 架构守卫与本地 `unit` 门禁。

反向验证方式：在两个新文件里各写一个同名类，脚本会以「新增」退出 1。
