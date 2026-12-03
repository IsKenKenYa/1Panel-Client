# 审查证据索引（本地记录，不进入 Git）

记录日期：2026-12-03
仓库：`/Volumes/FanXiangMac/MyOpenSource/Open1PanelApp`
分支：`dev-v2`
HEAD：`f926b2ee`
方式：只读静态审查；未运行构建、测试、代码生成。

## 1. 基线

| 项目 | 结果 | 命令 |
| --- | --- | --- |
| 工作区修改文件 | 164 | `git status --porcelain` |
| 未跟踪文件 | 3（审查时） | `git status --porcelain \| grep '??'` |
| 工作区增删 | +13,357 / -9,780 | `git diff --numstat` |
| 提交数 | 1,124 | `git rev-list --count HEAD` |
| 最近提交日期 | 2026-11-30 | `git log -1 --date=short` |
| 跟踪文件数 | 10,583 | `git ls-files \| wc -l` |
| `.git` 体积 | 282 MB | `du -sh .git` |

## 2. 规模

完整结果在 `metrics.json` / `metrics.md`。

| 项目 | 结果 |
| --- | --- |
| `lib` 非生成 Dart 文件 | 1,098 |
| `lib` 逻辑行 | 198,708 |
| 功能模块 | 34 |
| 模型文件 / 类 | 135 / 834 |
| API 客户端文件 | 40 |
| API 路径调用 / 不同路径 | 1,002 / 861 |
| POST 调用 / GET 调用 | 836 / 176 |
| Provider 文件 | 103 |
| Repository | 36 |
| 路由常量 | 141 |
| l10n 键（单语） | 4,377 |
| 测试文件 / 逻辑行 | 542 / 85,877 |
| 测试用例（`test` + `testWidgets`） | 2,701 + 489 |

## 3. 原生轨道

| 轨道 | 文件 / 逻辑行 |
| --- | --- |
| iOS SwiftUI | 94 / 23,478 |
| macOS SwiftUI | 82 / 18,816 |
| Windows WinUI3 | 85 / 28,725 |
| HarmonyOS ArkUI | 116 / 28,066 |
| Apple 共享 Swift Package | 37 / 6,685 |

## 4. 关键代码位置

| 问题 | 位置 |
| --- | --- |
| Shell 耦合 | `lib/features/shell/widgets/server_aware_page_scaffold.dart`（57 处引用）、`controllers/current_server_controller.dart`（41 处）、`shell_navigation.dart`（23 处） |
| 无引用桌面壳 | `lib/features/shell/platform/platform_adaptive_shell_page.dart:26`（全仓 0 处实例化） |
| 桌面壳重复 | `lib/ui/desktop/macos/app/macos_shell_content_page.dart` 与 `windows_shell_content_page.dart`，diff 210 行 |
| 平板双分支 | `lib/features/shell/app_shell_page.dart:106-115` |
| Provider 多实例 | `lib/config/app_route_entries.dart:444-482`、`:667`、`:955-965` |
| 连接级重建 | `lib/features/shell/connection_service_providers.dart:11-27` |
| 超大 Provider | `containers_provider.dart`（786 行）、`monitoring_provider.dart`（673 行）、`panel_account_security_provider.dart`（873 行） |
| 仓库可绕过 | `lib/features/containers/container_service.dart:36`、`:365`；`lib/features/server/panels/dpanel_module_sections.dart:86-116` |
| 模型重复 | `common_models.dart:88`/`app_models.dart:936`；`common_models.dart:540`/`setting_models.dart:176`；`common_models.dart:345`/`system_group_models.dart:3`；`setting_models.dart:68`/`setting_v2.dart:884` |
| 序列化分裂 | 135 个模型文件中 8 个使用 `@JsonSerializable`，124 个手写 `fromJson` |
| 私有解包 | `lib/api/v2` 中 `_unwrap` / `_extract` 约 170 处；`fallbackToRootMap: true` 48 处 |
| 重试失效 | `lib/core/network/interceptors/retry_interceptor.dart:35-57`（仅 GET/HEAD） |
| 超时分裂 | `api_constants.dart:14-19`、`panel_http_client.dart:11-13`、`github_release_api.dart:13-14` |
| DPanel 直连 | `dpanel_module_sections.dart:86-116` |
| 重复 API 客户端 | `snapshot_v2.dart`（无 Manager 入口）；`docker_v2.dart` 与 `container_v2.dart` 重复 image/network/volume 路径 |
| 桥接反向依赖 | `lib/core` 中 146 处相对 import 指向 `lib/features`，分布在 34 个文件 |
| 桥接大文件 | `lib/core/channel/native_channel_write_handlers.dart`（4,616 行） |
| 明文凭据 | `lib/core/storage/platform_secure_storage.dart:46-51`；`local_credential_vault.dart:91` |
| 空 facade | `lib/core/platform/services/platform_media_service.dart:22-27` |
| MDUI3 下载缺口 | `lib/features/files/providers/files_provider_system_part.dart:112-121` |
| 无用代码 | `lib/core/i18n/app_localizations.dart`（219 行，0 引用）；`ApiPaths` 仅 1 处使用 |
| 身份常量过期 | `lib/core/config/api_constants.dart:11`、`:24-26` |
| 文档签名错误 | `.env.example:12` 写 MD5，实现为 HMAC-SHA256（`onepanel_auth_headers.dart:23`） |

## 5. 门禁事实

| 项目 | 证据 |
| --- | --- |
| 存量告警 | `阶段总计划.md:111`、`:125`、`:342`（505 项） |
| analyze 管道 | `.github/workflows/flutter-ci.yml:56` |
| 守卫未入 CI | `test/scripts/test_runner.dart:310-315`；`.github/workflows/flutter-ci.yml:124` |
| live 测试空转 | `test/scripts/test_runner.dart:397-407` |
| 缺密钥早退 | `test/api_client/setting_update_verify_test.dart:26-30` |
| 集成测试手动 | `.github/workflows/flutter-integration.yml:3-4` |
| UI 测试范围 | `.github/workflows/flutter-ui-test.yml:48`（只跑 `test/ui`） |
| 覆盖率过期 | `coverage/lcov.info` 日期 2026-02-15；`coverage/baseline_phase0.json` 日期 2026-05-29 |
| 平台 paths | `ios-build.yml:7-13`、`macos-build.yml:7-13`、`windows-native-build.yml:7-13` |
| Flutter 版本 | 三个工作流写 `flutter-version: "3.x"` |

## 6. 文档

| 项目 | 结果 |
| --- | --- |
| 既有顶层文档 | 41 |
| 模块目录 / 文件 / 行数 | 38 / 175 / 37,268 |
| 2026-11 后修改 | 11 |
| 2026-05 到 2026-10 | 23 |
| 2026-05 前 | 7 |
| 阶段总计划 | 4,515 行；77 个批次行；63 verified、4 in_progress、4 blocked、5 planned、1 带补充说明 |

## 7. 未能验证的事项

- 未运行 `flutter analyze`、`flutter test`、`flutter build`、`xcodebuild`、`dotnet build`、`hflutter build hap`。
- 尝试运行 `dart run test/scripts/check_flutter_ui_guards.dart` 时，Flutter SDK 需要写入 `/Volumes/FXS100Pro/DevTools/Flutter/flutter/bin/cache`，被当前文件沙箱拒绝。
- 台账中的历史验证结果没有被重新执行，不能证明当前工作区仍然通过。
- 真实面板行为、浏览器兼容性、原生设备表现没有在本次审查中验证。

## 8. 证据文件

| 文件 | 内容 |
| --- | --- |
| `scan.py` / `metrics.json` / `metrics.md` | 代码规模、import 关系、重复类、模式计数 |
| `structure.py` / `structure.json` | 仓库、Provider、Service、路由结构 |
| `doc_inventory.py` / `doc_inventory.md` / `doc_inventory.json` | 文档清单与修改时间 |
| `evidence.md` | 本文件 |
