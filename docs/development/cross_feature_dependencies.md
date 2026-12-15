# 功能模块之间的横向依赖

> 记录日期：2026-12-03（迭代 I-46），数字复核 2026-12-15（迭代 E-103）
> 守卫：`test/scripts/check_cross_feature_imports.dart`，基线 `test/scripts/cross_feature_baseline.txt`
> 复现命令：`dart run test/scripts/check_cross_feature_imports.dart`

## 统计口径

一个功能模块 import 或 export 另一个功能模块的文件，计为一条横向依赖。守卫同时解析 `package:onepanel_client/features/...` 与相对路径（如 `../settings/providers/settings_provider.dart`），跳过整行注释。三种情况分开统计，不重复计入本文件：

| 类型 | 统计位置 | 数量 | 说明 |
| --- | --- | --- | --- |
| 功能模块 import `features/shell/**` | `check_architecture_boundaries.dart` 的 `feature_to_shell` | 0 处 | 共享设施已迁入 `lib/shared/shell` |
| `lib/core` import `lib/features/**` | 同上的 `core_to_features` | 18 处 | 核心通道与服务对功能层的反向引用 |
| 功能模块之间互相 import | 本文件与 `cross_feature_baseline.txt` | 10 条边、10 处 import | 本文件的治理对象 |

路由表 `lib/config/app_route_entries.dart` 引用各模块页面属于组合层职责，不计入横向依赖。

## 当前依赖清单（10 条边）

判定分四类：**双向**（两个模块互相 import，必须治理）、**上移**（共用能力应迁到 `lib/core` 或 `lib/shared`）、**合理**（引用方是真实使用者，保持单向即可）、**待决策**（涉及产品入口归属）。

| 源模块 | 目标文件 | 处数 | 判定 | 说明 |
| --- | --- | --- | --- | --- |
| `containers` | `files/files_service.dart` | 1 | 合理 | 容器文件浏览复用文件服务，保持单向 |
| `containers` | `files/widgets/dialogs/server_directory_picker_dialog.dart` | 1 | 合理 | 容器目录选择对话框，保持单向 |
| `containers` | `terminal/terminal_page.dart` | 1 | 合理 | 容器终端入口，保持单向 |
| `dashboard` | `settings/providers/settings_provider.dart` | 1 | 合理 | 仪表盘读取系统设置，保持单向 |
| `dashboard` | `settings/pages/upgrade_page.dart` | 1 | 合理 | 仪表盘跳转升级页，保持单向 |
| `monitoring` | `settings/pages/monitor_settings_page.dart` | 1 | 待决策 | `settings ↔ monitoring` 的一对双向边，待监控设置归口后消除 |
| `security` | `settings/providers/settings_provider.dart` | 1 | 合理 | 安全验证页读取面板安全入口配置；相对路径 import，E-103 纳入守卫统计 |
| `settings` | `monitoring/monitoring_provider.dart` | 1 | 待决策 | 同上 |
| `terminal` | `settings/pages/terminal_settings_page.dart` | 1 | 合理 | 终端设置页入口，保持单向 |
| `websites` | `security_gateway/providers/security_gateway_center_provider.dart` | 1 | 合理 | 网站页读取安全网关中心 Provider，保持单向 |

当前只剩 `settings ↔ monitoring` 一组双向边，其余 8 条为单向依赖。`settings` 与 `security`、`settings` 与 `terminal`、`dashboard → settings` 均为单向。

## 已归零的依赖

| 迁移内容 | 迭代 | 结果 |
| --- | --- | --- |
| 分组选择能力迁入 `lib/shared/group` | E-01 | `commands`、`cronjobs`、`host_assets`、`script_library` 四条边清零 |
| 设置页骨架迁入 `lib/shared/widgets` | E-02 | `app_update → settings` 清零 |
| 面板呈现能力迁入 `lib/shared/panels` | E-03 | `onboarding → server` 清零 |
| 应用锁迁入 `lib/core/security` | E-04 | `settings → security` 两条边清零 |
| 应用更新控制器、服务与缓存迁入 `lib/core/services/app_update` | E-28 | `settings → app_update` 三条边清零 |
| 终端外观配置迁入 `lib/core/services/terminal` | E-29 | `settings → terminal` 一条边清零 |
| 引导浮层迁入 `lib/shared/widgets` | E-72 | `server → onboarding` 两条边清零 |
| 网站证书服务迁入 `lib/core/services/website` | E-74 | `security_gateway → websites` 一条边清零 |
| 文件传输服务迁入 `lib/core/services/files` | E-76 | `vm → files` 一条边清零 |
| 备份账户服务迁入 `lib/core/services/backups` | E-77 | `settings → backups` 一条边清零 |
| 网站、域名、配置服务迁入 `lib/core/services/websites` | E-79 | `logs → websites` 一条边清零 |
| 面板 SSL 服务迁入 `lib/core/services/settings` | E-80 | `security_gateway → settings` 一条边清零 |
| 容器、应用、编排、OpenResty、SSH 与脚本库服务迁入 `lib/core/services` | E-83 | `apps → containers`、`backups → apps`、`security_gateway → openresty`、`terminal → ssh` 四条边清零 |
| 终端运行时模型迁入 `lib/data/models` 等服务与模型归位 | E-84 | `containers → terminal` 一条边清零 |
| 编排子域整体并入 `lib/features/containers/orchestration` | E-85 | `containers ↔ orchestration` 12 条边成为模块内部引用 |
| 面板账号安全入口迁入 `lib/shared/widgets/panel_account_settings_entry.dart` | E-103 | `settings → security` 一条边清零 |

## 迁移批次

| 批次 | 范围 | 状态 |
| --- | --- | --- |
| 第一批 | `GroupService` 上移 `lib/core/services`、分组选择能力迁入 `lib/shared/group` | 已完成（E-01） |
| 第二批 | `settings_scaffold` 上移、应用锁迁入 `lib/core/security` | 已完成（E-02、E-04） |
| 第三批 | 监控、终端、应用更新三组双向依赖归口 | 应用更新与终端外观已完成（E-80）；`settings ↔ monitoring` 待归口 |
| 第四批 | 容器与编排归属 | 已完成（E-85）：编排子域并入 `containers/orchestration`，路由与入口不变 |
| 第五批 | 安全验证页与设置页共用的账号入口 | 已完成（E-103）：迁入 `lib/shared/widgets`，保留 `security → settings` 一条单向依赖 |

## 守卫

`check_cross_feature_imports.dart` 按「源模块|目标路径」逐条比对基线，新增依赖直接失败并提示先迁到 core 或 shared；依赖减少时提示下调基线。脚本已接入 `run_all_guards` 与本地 `unit` 门禁；相对路径与 export 同样计入。

反向验证方式：把基线里任意一行删掉，脚本会以「现有 N 次，基线 0 次」退出 1；把某个 `package:onepanel_client/features/...` 或相对路径跨模块 import 加回源码，同样退出 1。
