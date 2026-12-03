# 平台能力开关与界面行为对照

> 记录日期：2026-12-03（迭代 I-64）
> 检查：`test/scripts/check_platform_capability_consumers.dart`，规则见文末
> 权威实现：`lib/core/platform/platform_capabilities.dart`

## 为什么需要这份对照

平台差异集中在一个对象里：`PlatformCapabilitiesSnapshot`。它把「这台机器能做什么」变成一组 `bool`。界面据此隐藏入口、换实现路径或提示不支持。

问题出在「开关存在但没人用」：一个开关没有调用方时，它既不能证明能力可用，也会让后来的人以为功能已经覆盖。这份对照表把每个开关与真实消费方、界面行为写在一起，并且用脚本检查「每个开关至少有一个生产调用方」。

## 开关清单

| 开关 | 判定条件 | 生产调用方 | 界面或流程行为 |
| --- | --- | --- | --- |
| `isOhos` | `TargetPlatform.ohos`，或 Android 目标平台且系统串含 `ohos` 或 `harmony` | `platform_file_service.dart`、`platform_diagnostics_service.dart` 等平台的 facade | Flutter OHOS 构建走 ArkTS 通道；其他平台走 Dart 或系统 API |
| `isDesktopHost` | 非 Web，且目标平台是 macOS、Windows、Linux | `lib/main.dart`、`platform_utils.dart` | 决定是否构建桌面壳；桌面壳使用导航侧栏与顶部工具栏 |
| `isMobileHost` | 非 Web，且是 OHOS、Android、iOS | `platform_utils.dart` 的输入设备判定 | 手机与平板形态使用触摸布局与抽屉导航 |
| `supportsBackgroundDownloader` | 非 Web，Android，非 OHOS | `transfer_manager_provider.dart`、`files_provider_system_part.dart`、`lib/main.dart` | 走 `flutter_downloader` 后台下载并轮询进度；Android 上同时开启 edge-to-edge |
| `supportsOpenDownloadedFile` | 非 Web，非 OHOS | `transfer_manager_page.dart` | 已下载文件显示「打开」动作；不支持的平台改为提示「不支持打开」并提供复制路径 |
| `supportsAndroidIntent` | 非 Web，Android，非 OHOS | `platform_file_service.dart`、`files_provider_system_part.dart` | 用 Android Intent 打开或分享文件 |
| `supportsNativeFilePicker` | 非 Web，OHOS | `platform_file_service.dart` | 文件选择走 ArkTS 选择器；其他平台走系统对话框 |
| `supportsNativeFileSave` | 非 Web，OHOS | `platform_file_service.dart` | 保存文件走 ArkTS 保存通道 |
| `supportsNativeDownloader` | 非 Web，OHOS | `transfer_manager_provider.dart` | 走 `OhosDownloadService`，进度由 EventChannel 推送，不轮询 |

## 删除的开关

I-64 删除了四个零调用方的开关，判断依据是「生产代码零引用，只有能力测试自己断言」：

| 开关 | 删除原因 |
| --- | --- |
| `supportsSecureStorage` | 生产与测试都没有引用，凭据存储按各平台实现自行决定 |
| `supportsNativeLogExport` | 生产零引用，日志导出由 OHOS 通道实现内部决定 |
| `supportsNativeMediaPreview` | 原调用方 `PlatformMediaService` 在 I-56 已删除，开关随之无主 |
| `supportsPasskeys` | 生产零引用，Passkey 是否可用由服务端设置与 `PasskeyService` 决定 |

四个开关如果将来有界面真的需要按平台判断，按本表登记并带上消费方再加回来。

## 一处有意保留的例外

`lib/core/config/logger_config.dart` 直接读 `dart:io` 的 `Platform` 判断是否为桌面，用于探测 `stdout.supportsAnsiEscapes` 与终端列数。这个判断需要真实宿主信息与标准输出能力，与 `PlatformCapabilities` 回答的「产品能力」不是同一类问题，因此保留 `dart:io` 读取，不并入能力对象。

## 检查规则

`check_platform_capability_consumers.dart` 做两件事：

1. `platform_capabilities.dart` 里每个 `bool` 开关必须在 `lib/` 的其他文件里至少被引用一次。零引用直接失败，提示删除开关或补上消费方。
2. 每个开关必须在本文件的「开关清单」表里出现，保证新增开关时同步登记界面行为。

检查已接入 CI 架构守卫与 `test_runner unit`。

## 新增开关时的步骤

1. 先确定界面或流程在哪种能力缺失时要换行为，再决定开关。
2. 在 `PlatformCapabilitiesSnapshot` 增加 `bool` 开关，判定条件写成一行可直接阅读的表达式。
3. 在至少一个生产文件里使用它。
4. 在本文件表格登记：开关、判定条件、调用方、界面行为。
5. 运行 `dart run test/scripts/check_platform_capability_consumers.dart` 与 `dart run test/scripts/test_runner.dart unit`。
