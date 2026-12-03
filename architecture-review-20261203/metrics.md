# 自动扫描指标

- lib 非生成 Dart 文件：1098
- lib 非生成逻辑行：198708
- test Dart 文件：542，逻辑行：85877
- provider 文件名匹配：103，ChangeNotifier 子类文件：98
- 路由常量：141，l10n key：8754（2 个 arb）
- API 注解：{}
- 同名类（跨文件重复定义）：26

## 分区逻辑行

- data: 35974
- core: 24275
- api: 12222
- features/websites: 11291
- features/files: 10911
- features/ai: 7498
- features/containers: 6539
- features/settings: 6417
- features/runtimes: 5929
- features/vm: 5917
- shared: 5377
- features/databases: 4778
- features/apps: 4738
- features/toolbox: 4557
- features/shell: 4119
- features/server: 3980
- features/backups: 3351
- features/cronjobs: 3126
- features/firewall: 2829
- features/security: 2569
- features/orchestration: 2546
- features/alert: 2530
- features/monitoring: 2431
- features/logs: 2373
- features/dashboard: 2175
- config: 2080
- features/ssh: 1953
- features/terminal: 1929
- ui: 1774
- features/openresty: 1676
- features/host_assets: 1476
- features/commands: 1423
- features/app_update: 1109
- features/processes: 1040
- features/group: 1038
- features/auth: 1033
- pages: 987
- features/script_library: 687
- features/security_gateway: 554
- lib: 509

## 最大文件

- lib/core/channel/native_channel_write_handlers.dart: 3958
- lib/config/app_route_entries.dart: 1446
- lib/api/v2/ai_v2.dart: 1066
- lib/data/models/toolbox_models.dart: 1032
- lib/data/models/setting_models.dart: 936
- lib/features/settings/terminal_settings_page.dart: 926
- lib/api/v2/file_v2.dart: 924
- lib/features/files/transfer_manager_page.dart: 890
- lib/api/v2/setting_v2.dart: 878
- lib/features/security/panel_account_security_provider.dart: 873
- lib/features/terminal/terminal_page.dart: 870
- lib/features/apps/installed_app_detail_page.dart: 868
- lib/features/websites/pages/website_ssl_accounts_actions_part.dart: 859
- lib/api/v2/website_v2.dart: 846
- lib/data/models/container_models.dart: 844
- lib/data/models/app_models.dart: 832
- lib/data/models/website_models.dart: 819
- lib/api/v2/container_v2.dart: 793
- lib/data/models/backup_account_models.dart: 788
- lib/features/containers/containers_provider.dart: 786
- lib/features/files/file_preview_page.dart: 784
- lib/data/models/website_ssl_crud_models.dart: 779
- lib/features/websites/website_ssl_page.dart: 764
- lib/data/models/common_models.dart: 760
- lib/data/models/database_models.dart: 733
- lib/data/models/website_aux_models.dart: 727
- lib/features/server/widgets/server_bento_metrics.dart: 725
- lib/api/v2/database_v2.dart: 720
- lib/features/vm/widgets/vm_instance_dialogs.dart: 716
- lib/features/monitoring/monitoring_provider.dart: 673

## 代码模式计数

- showSnackBar: 0
- showSnackBarAny: 2
- print: 0
- debugPrint: 0
- hardcoded_color: 40
- colors_const: 79
- edgeinsets_all_number: 40
- method_channel: 11
- try_block: 1119
- catch_any: 1055
- ignore_lint: 5
- todo: 4
- fixme: 4
- hack: 0
- deprecated_word: 7
- legacy_word: 141
- compat_word: 20
- navigator_push: 85
- setState: 606
- provider_watch: 69
- provider_read: 430
- dynamic_type: 5462
- todo_comment: 0

## 直接 import lib/api 的功能区文件数

- core: 1
- data: 35
- features/ai: 1
- features/auth: 1
- features/openresty: 1
- features/settings: 2

## 功能模块之间 import 次数前 40

- features/runtimes -> features/shell: 18
- features/server -> features/shell: 14
- features/containers -> features/orchestration: 12
- features/toolbox -> features/shell: 10
- features/settings -> features/shell: 9
- features/firewall -> features/shell: 9
- features/containers -> features/shell: 9
- features/websites -> features/shell: 9
- features/backups -> features/shell: 9
- features/logs -> features/shell: 8
- features/ssh -> features/shell: 8
- features/apps -> features/shell: 6
- features/cronjobs -> features/shell: 6
- features/shell -> features/ai: 5
- features/shell -> features/server: 5
- features/ai -> features/shell: 5
- features/shell -> features/security: 4
- features/files -> features/shell: 4
- features/processes -> features/shell: 4
- features/databases -> features/shell: 3
- features/commands -> features/group: 3
- features/operations_center -> features/shell: 3
- features/dashboard -> features/server: 3
- features/cronjobs -> features/group: 3
- features/host_assets -> features/group: 3
- features/settings -> features/security: 2
- features/shell -> features/apps: 2
- features/shell -> features/websites: 2
- features/shell -> features/files: 2
- features/shell -> features/vm: 2
- features/orchestration -> features/containers: 2
- features/containers -> features/terminal: 2
- features/containers -> features/files: 2
- features/containers -> features/server: 2
- features/commands -> features/shell: 2
- features/dashboard -> features/settings: 2
- features/dashboard -> features/shell: 2
- features/script_library -> features/group: 2
- features/script_library -> features/shell: 2
- features/server -> features/onboarding: 2

## 个平台代码行

- android: 2 文件 / 149 行
- ios: 94 文件 / 23478 行
- macos: 82 文件 / 18816 行
- linux: 2 文件 / 24 行
- windows: 85 文件 / 28725 行
- ohos: 116 文件 / 28066 行
- web: 0 文件 / 0 行
- shared: 37 文件 / 6685 行
