# 页面覆盖清单

> 生成方式：`dart run test/scripts/report_page_coverage.dart`（只输出报告，不阻断提交；`--strict` 时缺口存在退出 1）
> 统计日期：2026-12-04

清单记录「每个页面至少一个自动化用例」这一目标的差距。用例证据按页面主类名或文件名主干出现在测试目录里为判定依据。页面判定从 I-159 起要求文件里声明名字以 `Page` 结尾的类，`pages/` 下的动作辅助文件与 `part` 文件不再算页面，Dart 页面数由 178 修正为 163。

## 1. 当前数字

| 平台 | 页面数 | 有用例 | 缺用例 |
| --- | ---: | ---: | ---: |
| Dart（`lib/features` 与 `lib/ui`） | 163 | 138 | 25 |
| iOS（`ios/Runner/UI`） | 41 | 1 | 40 |
| macOS（`macos/Runner/UI`） | 35 | 1 | 34 |
| Windows（`windows/runner/native_host`） | 23 | 0 | 23 |
| HarmonyOS（`ohos/entry/src/main/ets/native_ui`） | 63 | 0 | 63 |

原生页面的「有用例」只统计测试工程里出现同名页面文件或类名的用例；iOS 与 macOS 现有的 `RunnerTests` 只覆盖容器日志相关页面，Windows 与鸿蒙的测试工程主要覆盖桥接约定，页面级用例为空。

## 2. Dart 页面缺口分布

缺用例 25 个，集中在：

| 模块 | 缺用例页面数 | 代表页面 |
| --- | ---: | --- |
| `websites` | 14 | `website_https_page.dart`、`website_log_page.dart` |
| `runtimes` | 5 | `php_config_page.dart`、`node_modules_page.dart` |
| `settings` | 3 | `feedback_center_page.dart`、`upgrade_page.dart` |
| 其余 3 个模块 | 3 | `openresty_source_editor_page.dart`、`system_log_entries_page.dart`、`host_diagnostics_page.dart` |

容器的 6 个页面在 I-154 补齐，编排的 4 个页面在 I-155 补齐，数据库的 7 个页面在 I-156 补齐，AI 的 6 个页面在 I-157 补齐，文件的 10 个页面在 I-158 补齐，工具箱的 5 个页面在 I-159 补齐；缺口从 73 个降到 25 个。

## 3. 原生页面缺口

| 平台 | 用例所在目录 | 可运行的验证命令 |
| --- | --- | --- |
| iOS | `ios/RunnerTests`（XCTest） | `xcodebuild -workspace ios/Runner.xcworkspace -scheme Runner -configuration Debug -destination 'generic/platform=iOS Simulator' build` 之后跑测试 scheme |
| macOS | `macos/RunnerTests`（XCTest） | `xcodebuild -workspace macos/Runner.xcworkspace -scheme Runner -configuration Debug build` 之后跑测试 scheme |
| Windows | `windows/runner/native_host/OnePanelNativeHost.Tests`（dotnet test） | `dotnet test windows/runner/native_host/OnePanelNativeHost.Tests/OnePanelNativeHost.Tests.csproj -c Debug` |
| HarmonyOS | `ohos/entry/src/ohosTest`（ArkTS 测试） | `hvigorw test` 或 DevEco 的 Test 运行；本机未安装 Flutter-OH 与 DevEco 时记为未验证 |

## 4. 与 100% 目标的差距

| 目标 | 当前 | 还差 |
| --- | --- | --- |
| Dart 页面：每页一个 widget 用例 | 138/163 | 25 |
| iOS 页面 | 1/41 | 40 |
| macOS 页面 | 1/35 | 34 |
| Windows 页面 | 0/23 | 23 |
| 鸿蒙页面 | 0/63 | 63 |

## 5. 执行顺序

1. Dart 页面按模块补齐，每个模块一个批次，与端点恢复批次合并成同一轮闭环。
2. Windows 页面用例在最容易跑的本机环境补齐（dotnet test）。
3. iOS 与 macOS 页面用例同批，跑两个 xcodebuild 测试。
4. 鸿蒙页面用例在本机无法运行时，用例与命令写进文档与 CI 配置，本地记为未验证原因。

## 6. 复跑

```bash
dart run test/scripts/report_page_coverage.dart            # 打印清单
dart run test/scripts/report_page_coverage.dart --strict   # 缺口存在时退出 1，供后续接入门禁
```
