# 门禁脚本参考

> 记录日期：2026-12-03（迭代 I-52），数字于 2026-12-13 复核。
> 用途：说明每个自动检查保护什么、失败时怎么处理、基线怎么调整。新增或修改脚本时同步更新本文件。

## 一次跑全部检查

```bash
dart run test/scripts/test_runner.dart unit
```

`unit` 会先依次运行本文件的全部检查，再跑单元测试子集。任一项失败即整体失败。CI 的 `flutter-ci.yml` 用同一批命令，两边口径一致。

## 检查清单

| 脚本 | 保护什么 | 基线文件 | 失败时怎么做 |
| --- | --- | --- | --- |
| `check_analyze_baseline.dart` | 静态分析的 info、warning、error 三类数量不回升 | `analyze_baseline.txt` | 修掉新出现的告警；确认是误报才调整基线 |
| `check_flutter_ui_guards.dart` | 四条规则：单文件 1500 行上限（超限需登记在遗留清单）、UI 层禁止 import `api/v2` 与 `package:dio`、对话框与提示必须走共享组件、`lib/features` 与 `lib/pages` 里手写 `Card(`、`ListTile(`、`Scaffold(` 的数量不超过上限 | 脚本内固定上限 | 按报错提示复用共享组件或改走 Service/Repository |
| `check_harmony_design_guards.dart` | `ohos/entry/src/main/ets/native_ui` 下 ArkTS 文件的设计规范：菜单与上下文菜单必须带系统材质参数、分栏模式必须设置占位与宽度、关键文件必须存在、材质声明必须使用指定风格 | 脚本内规则 | 按报错提示改 ArkTS 文件 |
| `check_architecture_boundaries.dart` | 三个方向的依赖边数：功能模块引用壳、核心层引用功能模块、功能模块转发核心层 | `architecture_boundaries_baseline.txt` | 新增依赖先迁到 `shared` 或 `core`；确实合理才调基线并写明原因 |
| `check_cross_feature_imports.dart` | 功能模块之间的横向依赖（41 条边、51 处 import） | `cross_feature_baseline.txt` | 先看 `docs/development/cross_feature_dependencies.md` 的判定，再决定上移还是调基线 |
| `check_duplicate_types.dart` | 同名公开类型（当前 0 个名字、0 处定义） | `duplicate_type_baseline.txt` | 合并或改名；清单见 `docs/development/duplicate_type_inventory.md` |
| `check_api_request_bodies.dart` | 客户端请求体是否缺上游 Go 结构体的必填字段 | `api_request_body_baseline.txt` | 按上游结构体补齐字段；清单见 `docs/development/api_request_body_inventory.md` |
| `check_doc_metrics.dart` | README、README.zh、CLAUDE 里的模型数、客户端数、模块数、路径数、调用数与真实代码一致 | 脚本内固定期望值 | 统计变化时同时改脚本与三份文档 |
| `generate_doc_index.dart --check` | `docs/development/index.md` 与目录结构一致 | 生成文件本身 | 运行一次 `dart run test/scripts/generate_doc_index.dart` |
| `check_empty_catches.dart` | 新增 `catch (...) {}` 空捕获 | `empty_catch_baseline.txt` | 补日志并写明容忍原因；基线只允许下调 |
| `check_log_packages.dart` | 新增不带包名的 `appLogger.d/i/w/e/t/f` 调用 | `log_package_baseline.txt` | 改用 `xWithPackage`；基线只允许下调 |
| `check_directory_layout.dart` | `lib/` 顶层目录必须在 8 个允许目录内；`lib/pages`、`lib/ui/mobile` 不得重建 | 脚本内清单 | 新能力放进已有目录；确有新目录需求先改脚本与架构地图 |
| `check_commit_messages.dart` | 最近 10 条非合并提交的头部符合 Conventional Commits 且带 `scope` | 无 | 本地钩子会先拦住；CI 只做复查；PR 平台合并提交（含浅克隆下的 `Merge <sha> into <sha>`）不参与校验 |
| `check_envelope_unwrapping.dart` | 新增 `response.data?['data']` 或 `response.data as Map/List` 这类手工解信封写法 | `envelope_unwrapping_baseline.txt` | 改用 `ApiResponseParser`；清单见 `envelope_unwrapping_inventory.md` |
| `check_workflow_triggers.dart` | 每个带 `paths` 过滤的工作流都把自身文件写进 `paths`；每个工作流都有 `name` 与 `on` | 无 | 按报错补上缺失项 |
| `check_unreferenced_files.dart` | `lib/` 下没有任何其他文件引用的 Dart 文件必须登记在允许清单里 | `unreferenced_file_allowlist.txt` | 删除该文件，或在清单里写「文件\|原因」 |
| `check_platform_capability_consumers.dart` | 平台能力开关必须有生产调用方，并且登记在对照表 | `platform_capability_matrix.md` | 删除该开关，或补上消费方与表格条目 |
| `check_duplicate_functions.dart` | 逐字符相同的函数体不得增长 | `duplicate_function_baseline.txt` | 提取共享实现；确需成对时登记基线；清单见 `duplicate_function_inventory.md` |
| `check_duplicate_endpoints.dart` | 同一个端点不得出现在多个客户端里 | `duplicate_endpoint_baseline.txt` | 改到唯一客户端；跨模块复用时登记基线；清单见 `duplicate_endpoint_inventory.md` |
| `check_channel_direct_api.dart` | 原生通道不得直接取 API 客户端 | `channel_direct_api_baseline.txt` | 改成调用服务或仓库；确需直接取用时登记基线；任务见 T-B31 |
| `check_raw_error_strings.dart` | 界面状态字段不得直接存放 `e.toString()` 的原始异常文本 | `raw_error_strings_baseline.txt` | 改用 `ErrorMessageUtils.userFacingMessage(error)`；清单见 `error_presentation_inventory.md` |
| `check_no_server_magic_string.dart` | `lib/` 里不得再出现「未配置服务器」的历史异常文本 | 无（要求 0 处） | 改用 `NoServerConfiguredException` 并按类型判断 |
| `check_machine_coded_exceptions.dart` | `Exception`/`StateError`/`ArgumentError` 的文本不得只由小写字母、数字与下划线组成（机器编码） | 无（要求 0 处） | 改用专门异常类型；需要文本时写完整中文说明 |
| `check_l10n_key_parity.dart` | 两份 ARB 的键集合与占位符必须一致；英文 ARB 的 `@键.placeholders` 声明必须与正文参数对应 | 无（要求 0 处差异） | 补齐缺失的键或参数并重新生成；当前各 4,782 个键 |
| `check_l10n_generated_sync.dart` | ARB 里的每个键都必须在三份生成文件里出现对应成员 | 无（要求 0 处缺失） | 运行 `flutter gen-l10n` 重新生成后再提交 |
| `check_l10n_generated_text.dart` | 生成文件里每条文案的字面量必须与 ARB 值一致（不含占位符与复数语法的键） | 无（要求 0 处不一致） | 运行 `flutter gen-l10n` 重新生成后再提交 |
| `report_api_coverage.dart --strict` | 接口定义里的每条路径都要有客户端方法；排除清单里的路径按理由放行 | `api_coverage_exclusions.txt` | 补客户端方法，或在排除清单里写清理由；清单只登记「按确定做法不建客户端」的路径 |

### 无调用方方法的统计口径

- 只统计 `lib/api/v2` 里公开方法的调用方；私有方法（名字以下划线开头）不计入，它们服务同一文件内的实现。
- 客户端文件之间或同一客户端文件内的同名调用计为有调用方，避免把内部转发误判为死代码。
- 同名方法在界面、仓库、服务或测试里出现即算有调用方，按名字出现判定，不做语义分析。
| `report_page_coverage.dart --strict` | 每个 Dart 页面至少一条用例；原生页面用 `--strict-native` 单独评估 | 无（Dart 页面要求 0 缺口） | 补页面 widget 用例；原生页面缺口不在本门禁内 |
| `check_harmony_page_inventory.dart` | 鸿蒙页面清单用例里的页面名必须与 `native_ui` 下的页面文件一致 | `PageInventory.test.ets` | 新增或删除鸿蒙页面时同步更新清单 |

## 基线的维护规则

1. 基线只允许下调。数量下降时脚本会打印「建议同步下调基线」，照着改。
2. 需要上调时，必须在基线文件里写注释说明原因，并在 `docs/development/architecture_governance_log.md` 对应迭代里记录。
3. 基线文件格式统一为「键 数量」或「键」，每行一个，`#` 开头为注释。

## 三类检查的区别

| 类型 | 例子 | 判定依据 |
| --- | --- | --- |
| 数量冻结 | 架构边界、同名类型、横向依赖、空捕获、日志包名 | 与基线逐条比对，超基线即失败 |
| 规则扫描 | UI 守卫、HarmonyOS 设计守卫、目录布局、请求体字段 | 按规则直接判断，不依赖基线 |
| 一致性 | 文档数字、文档索引、覆盖率 | 生成物与源头是否一致 |

## 与文档的关系

| 检查 | 配套文档 |
| --- | --- |
| 架构边界、横向依赖 | `architecture_map.md`、`cross_feature_dependencies.md` |
| 同名类型 | `duplicate_type_inventory.md` |
| 请求体字段 | `api_request_body_inventory.md` |
| 超时与重试 | `api_timeout_policy.md` |
| 文档索引 | `index.md`（生成文件） |

## 只展示的脚本

以下脚本只输出信息，不参与门禁，失败不影响提交流程。

| 脚本 | 作用 | 用法 |
| --- | --- | --- |
| `report_changed_coverage.dart` | 把 `lcov.info` 与 `git diff` 的变更文件求交，逐个文件给出覆盖率 | `flutter test --coverage <子集>` 之后运行 `dart run test/scripts/report_changed_coverage.dart --base <提交>`；不传 `--base` 时对比 `HEAD` |
| `report_large_files.dart` | 列出超过推荐行数阈值的文件（界面 800 行、逻辑 500 行），并单独列出超过 1500 行强制上限的文件 | `dart run test/scripts/report_large_files.dart --limit 25`；统计口径为非空非注释行 |

变更文件覆盖率的口径问题登记在 T-B23：全仓比值会被功能代码规模影响，而按变更文件统计能回答「这次改动有没有被用例覆盖」。在口径定下来之前，这个脚本只做展示。

## 已退役的门禁

| 脚本 | 退役日期 | 原因 |
| --- | --- | --- |
| `check_coverage_baseline.dart` | 2026-12-04（I-143） | 按人类决策，行覆盖率不再作为门禁；完成度改由「接口端点覆盖」与「页面用例覆盖」两个清单驱动（见 `api_coverage_inventory.md` 与 `page_coverage_inventory.md`）。`flutter-coverage.yml` 同时删除；需要看行覆盖率时手动执行 `flutter test --coverage` 再用 `report_changed_coverage.dart` 展示。 |

大文件的规模治理范围与顺序登记在 T-B24；强制上限本身由 `check_flutter_ui_guards.dart` 阻断，推荐阈值只做展示。
