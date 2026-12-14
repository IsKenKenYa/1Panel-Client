# 功能模块之间的横向依赖

> 记录日期：2026-12-03（迭代 I-46），数字复核 2026-12-14（迭代 E-01）
> 守卫：`test/scripts/check_cross_feature_imports.dart`，基线 `test/scripts/cross_feature_baseline.txt`
> 复现命令：`dart run test/scripts/check_cross_feature_imports.dart`

## 统计口径

一个功能模块 import 另一个功能模块的文件，计为一条横向依赖。三种情况分开统计，不重复计入本文件：

| 类型 | 统计位置 | 数量 | 说明 |
| --- | --- | --- | --- |
| 功能模块 import `features/shell/**` | `check_architecture_boundaries.dart` 的 `feature_to_shell` | 0 处 | 共享设施已迁入 `lib/shared/shell`（I-271） |
| `lib/core` import `lib/features/**` | 同上的 `core_to_features` | 140 处 | 核心反向依赖，属于 T-B01 与 T-B13 |
| 功能模块之间互相 import | 本文件与 `cross_feature_baseline.txt` | 33 条边、39 处 import | 本文件的治理对象 |

路由表 `lib/config/app_route_entries.dart` 引用各模块页面属于组合层职责，不计入横向依赖。

## 依赖清单与判定

判定分四类：

- **双向**：两个模块互相 import，必须治理。
- **上移**：被引用的文件是被多个模块共用的能力，应迁到 `lib/core` 或 `lib/shared`。
- **合理**：被引用方提供数据或服务，引用方是其真实使用者，保持单向即可。
- **待决策**：涉及产品入口与用户习惯，需要人类先定归属。

| 源模块 | 目标文件 | 处数 | 判定 | 处理方向 |
| --- | --- | --- | --- | --- |
| `containers` | `orchestration/compose_page.dart` | 1 | 待决策 | T-B15：合并编排到容器，或把共享页面与 Provider 上移 |
| `containers` | `orchestration/image_page.dart` | 1 | 待决策 | 同上 |
| `containers` | `orchestration/network_page.dart` | 1 | 待决策 | 同上 |
| `containers` | `orchestration/volume_page.dart` | 1 | 待决策 | 同上 |
| `containers` | `orchestration/providers/compose_provider.dart` | 2 | 待决策 | 同上 |
| `containers` | `orchestration/providers/image_provider.dart` | 2 | 待决策 | 同上 |
| `containers` | `orchestration/providers/network_provider.dart` | 2 | 待决策 | 同上 |
| `containers` | `orchestration/providers/volume_provider.dart` | 2 | 待决策 | 同上 |
| `orchestration` | `containers/containers_page_create_dialogs.dart` | 1 | 待决策 | 同上 |
| `orchestration` | `containers/containers_page_image_dialogs.dart` | 1 | 待决策 | 同上 |
| `settings` | `app_update/providers/app_update_controller.dart` | 2 | 双向 | 控制器上移，或改由路由注入 |
| `settings` | `app_update/services/app_update_cache_service.dart` | 1 | 双向 | 同上 |
| `settings` | `security/app_lock_controller.dart` | 2 | 上移 | 已完成（E-04）：控制器迁入 `lib/core/security` |
| `settings` | `security/app_lock_gate.dart` | 1 | 上移 | 已完成（E-04）：路由守卫迁入 `lib/core/security` |
| `settings` | `terminal/services/terminal_appearance.dart` | 1 | 双向 | 终端外观归口后再单向引用 |
| `terminal` | `settings/terminal_settings_page.dart` | 1 | 双向 | 同上 |
| `settings` | `monitoring/monitoring_provider.dart` | 1 | 双向 | 监控设置归口后再单向引用 |
| `monitoring` | `settings/monitor_settings_page.dart` | 1 | 双向 | 同上 |
| `onboarding` | `server/panels/panel_presentation.dart` | 1 | 上移 | 已完成（E-03）：面板呈现与模块分区迁入 `lib/shared/panels` |
| `server` | `onboarding/coach_mark_overlay.dart` | 2 | 已完成 | E-72：引导浮层迁入 `lib/shared/widgets/coach_mark_overlay.dart` |
| `websites` | `security_gateway/providers/security_gateway_center_provider.dart` | 1 | 双向 | 安全网关 Provider 上移，或改由路由注入 |
| `security_gateway` | `websites/services/website_certificate_service.dart` | 1 | 双向 | 同上 |
| `apps` | `containers/container_service.dart` | 1 | 合理 | 应用详情需要容器状态，保持单向 |
| `backups` | `apps/app_service.dart` | 1 | 合理 | 备份记录需要应用信息，保持单向 |
| `containers` | `files/files_service.dart` | 1 | 合理 | 容器文件浏览复用文件服务，保持单向 |
| `containers` | `files/widgets/dialogs/server_directory_picker_dialog.dart` | 1 | 合理 | 目录选择对话框，可随文件模块一起上移 |
| `containers` | `terminal/models/terminal_runtime_models.dart` | 1 | 合理 | 终端数据模型，可迁到 `lib/data/models` |
| `containers` | `terminal/terminal_page.dart` | 1 | 合理 | 容器终端入口，保持单向 |
| `vm` | `files/services/file_transfer_service.dart` | 1 | 合理 | ISO 上传复用传输服务，保持单向 |
| `logs` | `websites/services/websites_service.dart` | 1 | 合理 | 网站日志入口，保持单向 |
| `terminal` | `ssh/services/ssh_service.dart` | 1 | 合理 | 终端复用 SSH 会话，保持单向 |
| `dashboard` | `settings/settings_provider.dart` | 1 | 合理 | 仪表盘读取设置，保持单向 |
| `dashboard` | `settings/upgrade_page.dart` | 1 | 合理 | 仪表盘跳转升级页，保持单向 |
| `settings` | `backups/services/backup_account_service.dart` | 1 | 合理 | 清除缓存需要备份账户服务，保持单向 |
| `security_gateway` | `settings/panel_ssl/services/panel_ssl_service.dart` | 1 | 已完成 | 面板 SSL 服务迁入 `lib/core/services/settings/panel_ssl_service.dart` |
| `security_gateway` | `openresty/services/openresty_service.dart` | 1 | 合理 | 安全网关复用 OpenResty 服务，保持单向 |

## 迁移批次

按「改动面小、调用方都干净」优先，与在途修改文件的实际状态绑定：

| 批次 | 范围 | 前置条件 | 状态 |
| --- | --- | --- | --- |
| 第一批 | `GroupService` 上移到 `lib/core/services` | 无 | 已完成（I-45） |
| 第二批 | 分组选择能力上移 `lib/shared/group` | 无 | 已完成（E-01）：状态、列表、编辑与选择面板整条能力迁入，四条横向依赖清零 |
| 第三批 | `settings_scaffold` 上移、应用锁迁到 `lib/core/services` | `settings` 与 `shell` 的相关文件提交 | 已完成（E-02 迁骨架，E-04 迁应用锁到 `lib/core/security`） |
| 第四批 | 监控、终端、应用更新三组双向依赖归口 | 对应模块文件提交 | 等待 |
| 第五批 | 容器与编排归属 | 人类先定 D2（合并或上移） | 待决策 |

## 守卫

`check_cross_feature_imports.dart` 按「源模块|目标路径」逐条比对基线，新增依赖直接失败并提示先迁到 core 或 shared；依赖减少时提示下调基线。脚本已接入 CI 架构守卫与本地 `unit` 门禁。

反向验证方式：把基线里任意一行删掉，脚本会以「现有 N 次，基线 0 次」退出 1。
