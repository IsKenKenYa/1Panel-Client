# 架构治理迭代记录

> 分支：`architecture-governance-20261203`（从 `dev-v2` 的 `f926b2ee` 建立）
> 记录日期：2026-12-03
> 目的：每一轮只处理一个痛点，留下可复核的改动范围、验证结果、保留项与下一轮建议。人类审阅本文件后再决定是否继续。
> 配套：[体检报告](architecture_audit_20261203.md)、[架构地图](architecture_map.md)、[治理任务池](governance_backlog.md)

## 迭代规则

1. 一轮只做一个主题，提交按类别分开，不与上一轮或下一轮混在一起。
2. 每轮先确认删除或修改对象的真实调用方；找不到引用才删除，仍被测试引用的保留并记录原因。
3. 每轮至少执行：相关守卫、`flutter analyze --no-pub lib`、定向测试；涉及全局依赖时再跑 `dart run test/scripts/test_runner.dart unit`。
4. 验证失败不提交；验证通过后先提交代码，再提交本轮文档。
5. 需要产品判断、兼容取舍或破坏性迁移的事项，记录到“待决策”，不擅自扩大范围。

## I-01 删除无引用实现与未使用依赖

- 日期：2026-12-03
- 主题：Deletion over Accumulation。处理零引用文件、只有一处调用的浅层常量类、未使用依赖和错放的测试依赖。
- 对应任务：T-A06；对应问题 P2-3、P1-12 的一部分。

### 为什么选这个点

前一轮审查发现多个“看起来仍在用、实际没有任何入口”的实现。它们不影响功能，却持续增加阅读与搜索成本。这个点风险最低、验证最直接，适合作为第一个真正落地的改动。

### 删除与保留的边界

| 对象 | 引用检查 | 处理 |
| --- | --- | --- |
| `lib/features/shell/platform/platform_adaptive_shell_page.dart`（原始 726 行） | 全仓 0 处实例化，只有文件内部自引用 | 删除 |
| `lib/core/i18n/app_localizations.dart`（219 行） | 全仓 0 处 import | 删除 |
| `ApiPaths`（52 行常量与路径辅助） | 只有 `one_panel_adapter.dart` 一处使用 | 把该处改为路径字面量后删除 |
| `retrofit`、`retrofit_generator` | 全仓 0 处 `@RestApi` / package 引用 | 删除依赖 |
| `freezed`、`freezed_annotation` | 全仓 0 处 `@freezed` / package 引用 | 删除依赖 |
| `mockito` | 测试使用，原先放在生产依赖 | 移到 `dev_dependencies` |
| `SnapshotV2Api` | 生产代码 0 处使用，但 `test/api_client/phaseC_batch3_contract_alignment_test.dart` 直接引用 | 保留；删除需要先迁移该测试 |

`SnapshotV2Api` 的保留是刻意的：它现在只服务一条契约测试，不能算完全无引用。把它和测试迁移放到后续单独一轮，避免本轮同时改生产客户端与测试。

### 改动清单

- 删除 `lib/features/shell/platform/platform_adaptive_shell_page.dart`。
- 删除 `lib/core/i18n/app_localizations.dart`。
- `lib/core/config/api_constants.dart` 删除 `ApiPaths` 类。
- `lib/data/panels/one_panel_adapter.dart` 把 `ApiPaths.dashboardBaseOs` 改为 `'/dashboard/base/os'`。
- `pubspec.yaml` 删除 Retrofit、Freezed 四项依赖；`mockito` 移至开发依赖。
- `pubspec.lock` 随 `flutter pub get` 更新。

### 验证结果

| 检查 | 结果 |
| --- | --- |
| `flutter pub get` | 成功；移除 11 个不再被依赖的包（ansicolor、freezed、freezed_annotation、frontend_server_client、hotreloader、lean_builder、protobuf、retrofit、retrofit_generator、xxh3 等） |
| `dart run test/scripts/check_harmony_design_guards.dart` | 通过，94 个 ArkTS 文件 |
| `dart run test/scripts/check_flutter_ui_guards.dart` | 通过，1,096 个 Dart 文件 |
| `flutter analyze --no-pub lib` | `No issues found!` |
| `flutter test test/features/shell test/data test/core/config --no-pub` | 111 项通过，1 项跳过 |
| `dart run test/scripts/test_runner.dart unit` | 退出 0，全部套件通过 |

### 规模变化

- 非生成 `lib` Dart 文件：1,098 → 1,096。
- `lib` 逻辑行减少约 900 行（两个整文件加浅层常量类）。
- 直接依赖减少 4 项，开发依赖减少 2 项、增加 1 项（`mockito` 归位）。

### 提交

- `609d99c8 refactor(architecture): 删除无引用页面与浅层 API 路径常量`
- `118baa59 chore(deps): 移除未使用依赖并归位 mockito`

### 回退方式

两个提交都只包含本轮文件，可以按提交单独回退；不涉及前一轮文档提交，也不涉及工作区里原有的在途改动。

### 本轮没有做的事

- 没有处理 `SnapshotV2Api`，因为它仍被测试引用。
- 没有处理工作区里 164 个既有修改文件；这些不属于本轮，也没有提交。
- 没有修改 CI、测试门禁与架构守卫接入方式。

### 下一轮建议

I-02 优先做 CI 门禁修复（T-A02、T-A03）：把 analyze 的退出码修正、把两个架构守卫接入 CI、固定 Flutter 版本。理由是它改动范围小，却能保护后续所有结构治理；本轮刚证明了守卫与 analyze 是有效的，下一步应该让它们在 CI 里自动执行。

如果希望优先处理结构问题，可以改做 T-B01（把 Shell 共享页面骨架、服务器上下文、路由工具上移），但那会改动一百多处 import，适合在 CI 门禁修好之后进行。

### 待人类决定

- 505 项存量 analyze 告警的处理方式：一次清零，还是建立“数量只降不升”的基线。这个决定直接影响 I-02 的验收标准。
- `SnapshotV2Api` 的契约测试是否可以用 `SettingV2Api` 的同等用例替代；如果认为没有必要保留这条测试，下一轮可以删除客户端与测试。
