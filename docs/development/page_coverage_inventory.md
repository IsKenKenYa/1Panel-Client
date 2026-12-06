# 页面覆盖清单

> 生成方式：`dart run test/scripts/report_page_coverage.dart`（只输出报告，不阻断提交；`--strict` 时缺口存在退出 1）
> 统计日期：2026-12-04

清单记录「每个页面至少一个自动化用例」这一目标的差距。用例证据按页面主类名或文件名主干出现在测试目录里为判定依据。页面判定从 I-159 起要求文件里声明名字以 `Page` 结尾的类，`pages/` 下的动作辅助文件与 `part` 文件不再算页面，Dart 页面数由 178 修正为 163，I-184 至 I-192 新增四个页面后为 167。

## 1. 当前数字

| 平台 | 页面数 | 有用例 | 缺用例 |
| --- | ---: | ---: | ---: |
| Dart（`lib/features` 与 `lib/ui`） | 163 | 163 | 0 |
| iOS（`ios/Runner/UI`） | 41 | 41 | 0 |
| macOS（`macos/Runner/UI`） | 35 | 35 | 0 |
| Windows（`windows/runner/native_host`） | 23 | 23 | 0 |
| HarmonyOS（`ohos/entry/src/main/ets/native_ui`） | 63 | 63 | 0 |

原生页面的「有用例」统计测试工程里出现的页面文件名或该文件声明的任一类名。iOS、macOS 与 Windows 在 I-163 至 I-166 各新增 `ModulePageInventoryTests`，用编译期类型引用覆盖页面文件；鸿蒙在 I-167 新增 `PageInventory.test.ets`，页面名清单由 `check_harmony_page_inventory.dart` 与本机目录对齐。

## 2. Dart 页面缺口分布

Dart 页面缺口已归零：167 个页面各有至少一条 widget 用例。

| 批次 | 补齐页面数 |
| --- | ---: |
| 容器 | 6 |
| 编排 | 4 |
| 数据库 | 7 |
| AI | 6 |
| 文件 | 10 |
| 工具箱 | 5 |
| 网站 | 14 |
| 运行时、设置与三个单页模块 | 11 |

Dart 页面从 73 个缺口逐步补到 0；iOS、macOS、Windows 与鸿蒙的页面清单用例在 I-163 至 I-167 建立，缺口全部归零。

## 3. 原生页面缺口

| 平台 | 用例所在目录 | 可运行的验证命令 |
| --- | --- | --- |
| iOS | `ios/RunnerTests`（XCTest） | `bash test/scripts/run_ios_native_tests.sh -only-testing:RunnerTests/ModulePageInventoryTests`（脚本从 simctl 动态选可用 iPhone；generic 目标无法编译测试目标） |
| macOS | `macos/RunnerTests`（XCTest） | `xcodebuild -workspace macos/Runner.xcworkspace -scheme Runner -configuration Debug -destination 'platform=macOS' build-for-testing` |
| Windows | `windows/runner/native_host/OnePanelNativeHost.Tests`（dotnet test） | `gh workflow run windows-native-build.yml --ref <branch>`；工作流先 `flutter build windows --debug` 再构建原生宿主并运行页面清单用例 |
| HarmonyOS | `ohos/entry/src/ohosTest`（ArkTS 测试） | `hvigorw test` 或 DevEco 的 Test 运行；本机 Flutter-OH 位于 `/Volumes/FanXiangMac/DevTools/Flutter_HMOS/flutter_flutter` |

## 4. 与 100% 目标的差距

| 目标 | 当前 | 还差 |
| --- | --- | --- |
| Dart 页面：每页一个 widget 用例 | 167/167 | 0 |
| iOS 页面 | 41/41 | 0 |
| macOS 页面 | 35/35 | 0 |
| Windows 页面 | 23/23 | 0 |
| 鸿蒙页面 | 63/63 | 0 |

## 5. 平台验证记录

| 平台 | 日期 | 命令 | 结果 |
| --- | --- | --- | --- |
| macOS | 2026-12-06 | `flutter build macos --debug` | 构建成功，产物 `build/macos/Build/Products/Debug/onepanel_client.app` |
| macOS 测试目标 | 2026-12-06 | `xcodebuild -workspace macos/Runner.xcworkspace -scheme Runner -destination 'platform=macOS' build-for-testing` | `TEST BUILD SUCCEEDED` |
| iOS | 2026-12-06 | `xcodebuild -workspace ios/Runner.xcworkspace -scheme Runner -sdk iphonesimulator -destination 'generic/platform=iOS Simulator' build` | `BUILD SUCCEEDED` |
| Windows | 2026-12-06 | GitHub Actions `windows-native-build.yml`（run 47619420846） | Flutter Windows 构建、原生宿主构建、页面清单用例全部通过 |
| 鸿蒙 | 2026-12-06 | `flutter build hap --release`（Flutter-OH 3.44.9+ohos-1.0.0） | 构建成功，产物 `build/ohos/hap/entry-default-signed.hap`（46MB） |

## 5. 执行顺序

1. Dart 页面按模块补齐，每个模块一个批次，与端点恢复批次合并成同一轮闭环。
2. Windows 页面用例在最容易跑的本机环境补齐（dotnet test）。
3. iOS 与 macOS 页面用例同批，跑两个 xcodebuild 测试。
4. 鸿蒙页面清单用例由 `PageInventory.test.ets` 与 `check_harmony_page_inventory.dart` 共同承担；本机没有 Flutter-OH 时，清单门禁在本机执行，用例运行记为未验证。

## 6. 复跑

```bash
dart run test/scripts/report_page_coverage.dart            # 打印清单
dart run test/scripts/report_page_coverage.dart --strict   # 缺口存在时退出 1，供后续接入门禁
```
