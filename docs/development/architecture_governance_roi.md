# 架构治理 ROI 排序（2026-12-04，I-80 更新）

这份表回答一个问题：剩下的治理任务里，先做哪些能用较少投入换来较大结构收益。

## 评分口径

| 分数 | 收益 | 投入 | 风险 |
| --- | --- | --- | --- |
| 1 | 只改善文档或局部命名 | 半天内可完成 | 几乎只改独立文件 |
| 2 | 消除一处重复或补一项门禁 | 一到两天 | 需要定向测试 |
| 3 | 解除一个模块的耦合或补一类门禁 | 三到五天 | 触及几十个文件 |
| 4 | 改变模块边界或状态所有权 | 一周以上 | 需要行为基线保护 |
| 5 | 解除全局阻塞或消除核心重复 | 跨多轮迭代 | 需要产品决策或大量回归 |

ROI = 收益 / (投入 × 风险)。分数是工程判断，仅用于排序参考。前置任务不参与排序，先按阻塞关系处理。

## 当前基线（本轮实测）

| 项目 | 数值 | 取得方式 |
| --- | --- | --- |
| 静态分析 | 0 info、0 warning、0 error | `flutter analyze --no-pub` |
| 单元门禁 | 通过 1393 项、跳过 4 项 | `test_runner unit` |
| UI 门禁 | 通过 655 项、跳过 0 项 | `test_runner ui` |
| 架构边界 | `feature_to_shell` 157/157、`core_to_features` 146/146、`feature_reexport_core` 0/0 | `check_architecture_boundaries.dart` |
| 横向依赖 | 41 条边、51 处 import 冻结 | `check_cross_feature_imports.dart` |
| 同名类型 | 10 个名字、20 处定义 | `check_duplicate_types.dart` |
| 重复函数 | 2 组、5 处实现 | `check_duplicate_functions.dart` |
| 手工解信封 | 39 处 | `check_envelope_unwrapping.dart` |
| 请求体缺字段 | 20 条 | `check_api_request_bodies.dart` |
| 孤立文件 | 7 个已登记、0 个未登记 | `check_unreferenced_files.dart` |
| 空捕获 | 3 处 | `check_empty_catches.dart` |
| 裸日志调用 | 0 处 | `check_log_packages.dart` |
| 代码规模 | 33 个功能模块、125 个模型文件、39 个客户端、868 条路径、1,017 处调用 | `check_doc_metrics.dart` |
| 单元子集覆盖率 | 实测 8.5%，下限 8.0%（I-91 重新测量；原 9.9% 是 I-13 的旧值，分母随功能代码增长已变大） | `coverage_baseline.txt` |
| 门禁脚本 | 22 个接入 unit 与 CI | `test_runner.dart`、`flutter-ci.yml` |

## 已完成的七十九轮迭代（按主题归并）

| 范围 | 迭代 | 内容 |
| --- | --- | --- |
| 门禁与工具链 | I-02 至 I-08、I-30、I-32、I-35 | 静态分析基线归零、测试统计如实、live 配置统一、提交消息机器校验、文档索引与数字守卫 |
| 覆盖率与缺密钥 | I-13 至 I-17 | 覆盖率基线、212 处缺密钥早退改成声明层 skip |
| 文档收口 | I-18、I-24 至 I-29 | 36 份历史文档归档并加历史标注，TESTING 与 CODE_WIKI 更正 |
| 严格检查 | I-21 至 I-23、I-31 | `strict-casts` 覆盖核心、共享、仓库、面板与脚本 |
| 超时与重试 | I-33、I-34 | 命名超时常量集中到 `api_timeout_policy.dart`，默认超时收进策略模块 |
| 可观测性 | I-36 至 I-40 | 空捕获补日志并加守卫、IPv4 与 IPv6 与 URL 脱敏、275 处裸日志补包名、Web 日志写入 IndexedDB |
| 目录与壳 | I-41、I-42 | `lib/pages` 与 `lib/ui/mobile` 删除，指标语义色收进 core |
| 缓存与基类 | I-43 至 I-45 | 分组缓存按服务器隔离、服务基类瘦身、分组服务上移核心层 |
| 横向依赖与同名类型 | I-46 至 I-49 | 清单与守卫，删除四组同名定义与两组无调用方副本 |
| 请求体与信封 | I-50、I-51、I-53、I-54、I-61 | 容器删除接口按上游字段发送、请求体对照 Go 结构体的脚本、37 加 17 处解信封收口、私有解包方法删除 |
| 工作流与孤立文件 | I-55、I-60 | 工作流自身触发路径检查、孤立文件检查 |
| 无引用实现清理 | I-05、I-56 至 I-59 | 删除 `SnapshotV2Api`、媒体预览 facade、遗留认证模块（1,150 行）、10 个模型文件（1,890 行）、10 个界面组件（824 行） |
| 重复函数收口 | I-63 至 I-71 | 重复函数扫描接入门禁，6 组降到 2 组；防火墙页签、发布通道文案、运行态初始化、容器汇总类型与文件工具共 15 处实现合并或改名 |
| Provider 状态骨架 | I-81 | 近似重复扫描找出编排模块五个 Provider 的同构状态流转，收进基类；五个文件从 384 行减到 241 行，70 项用例通过 |
| 同构页面合并 | I-82 | 防盗链与 CORS 两个 96 行页面合并成一个按参数配置的页面，顺带修正开关请求体里 `enable` 被旧值覆盖的问题，新增四条页面用例 |
| 错误文案治理 | I-83 至 I-87 | 文件、数据库、虚拟机、网站与五个小模块共 45 处原始异常文本清零，剩 `ai` 页面 5 处；新增 `check_raw_error_strings` 门禁与逐次下调的基线，清单见 `error_presentation_inventory.md` |
| 异常类型化 | I-90 | 「未配置服务器」从比对异常文本改为 `NoServerConfiguredException`：7 处抛出、14 处判断、6 段仓库翻译代码删除；新增 `check_no_server_magic_string` 门禁 |
| 门禁复测 | I-91 | 十七个守卫全绿，`unit` 1389 项、`ui` 655 项；覆盖率重新测量为 8.5%，下限按实测下调到 8.0 并记录原因 |
| 取消判定类型化 | I-92 | 下载取消从比对 `cancelled` 文本改为 `isRequestCancelled`（内部用 `CancelToken.isCancel`），新增三例覆盖旧实现的误判场景 |
| 校验失败类型化 | I-93 | 工具箱设备页五种校验失败原因从字符串编码改为 `ToolboxDeviceIssue` 枚举，页面改用穷尽 `switch`，`error` 字段不再兼作校验编码 |
| 面板骨架归一 | I-94 | 工具箱五个面板 Provider 的读取与变更脚手架收进 `ToolboxSnapshotProvider`：重复的 25 行变更骨架从五份减到一份，净减 32 行 |
| 变更覆盖率可见 | I-95 | 新增 `report_changed_coverage` 展示脚本：197 个变更文件里 70 个有覆盖、120 个零覆盖、7 个无数据；脚本不入门禁，为 T-B23 的口径决策提供依据 |
| 页签交互归一 | I-96 | 防火墙三个规则页签的 `_loadRules` 与 `_toggleSelected` 各 14 行重复收敛进共享 mixin，净减 38 行；页签只传 Provider 与筛选条件 |
| 空分页归一 | I-97 至 I-98 | 仓库层 20 处加服务与 Provider 16 处空分页写法收敛为 `emptyPageResult<T>()`，合计净减 49 行；默认分页语义只有一处定义，另有新增用例覆盖默认页信息 |
| 仓库职责统一 | I-72、I-73 | 容器模块与网站模块共 4 处绕过仓库的客户端获取收进仓库，`lib/features` 直连客户端从 10 处降到 3 处 |
| 请求体与上游一致 | I-75、I-77 至 I-79、I-108 | 数据库删除按类型分派端点、Fail2ban 与设备配置按单项提交、交换分区按 `SwapHelper` 提交，I-108 删除未被调用的 IPv6 配置入口；基线从 24 条降到 19 条 |
| 测试与门禁修复 | I-74、I-76 | 同名类型 `ContainerStats` 改名，数据库布局策略用例改为断言当前实现，新增门禁范围与策略用例两个任务 |
| 决策记录 | I-100 | 新建 `architecture_decisions.md`：6 条已定、5 条待决策、2 条已放弃；新增 T-B25、T-B26 两个任务，界面门禁复测 655 项通过 |
| 目录下载提示 | I-101 | 守卫从抛出编码异常改为 `DirectoryDownloadNotSupportedException`，页面给出「目录不支持下载」；新增本地化键与一例回归用例 |
| 编码异常门禁 | I-102 | 新增 `check_machine_coded_exceptions`：`Exception`/`StateError`/`ArgumentError` 的文本若只由小写字母、数字与下划线组成即失败；当前 0 处，防回归用 |
| 本地化键门禁与地图刷新 | I-103 至 I-107 | 三个本地化脚本覆盖键集合与占位符、英文元数据声明、生成文件成员与文案正文（比对 8,356 条）；四次临时探针都验证能报出问题；架构地图修正 4 行过期数字、新增 5 行单一来源条目 |
| 端点重复治理 | I-109 至 I-111 | I-109 删除容器客户端里两个重复 PHP 容器配置方法；I-110 扫描出 79 个跨客户端重复端点并新增 `check_duplicate_endpoints` 冻结存量；I-111 删除容器客户端的 6 个编排重复端点与 1 个无调用方端点，重复从 79 降到 73，容器「新建 Compose」改取编排客户端 |

## 剩余任务排序

前置条件不满足的任务在表里标出阻塞原因，排序只对可以立即动手的任务给出名次。

| 排名 | 任务 | 收益 | 投入 | 风险 | ROI | 阻塞原因 |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | T-B23 覆盖率按变更文件统计的第二口径 | 3 | 2 | 2 | 0.75 | 需要人类确认是否接受双口径 |
| 2 | T-B21 错误文案最后 5 处（`ai` 页面） | 2 | 1 | 1 | 2.00 | 5 个页面带在途改动 |
| 3 | T-B19 门禁用例发现范围（顶层页面与 provider 用例是否并入 `unit`） | 2 | 1 | 1 | 2.00 | 待人类决定并入 `unit` 还是单独建 `features` 目标 |
| 4 | T-C13 统一文档里的「API 模块数」与「功能模块数」两种口径 | 2 | 1 | 1 | 2.00 | 待人类决定措辞 |
| 5 | T-B20 策略用例改为行为断言（`test/features` 下的 `*_policy_test.dart`） | 2 | 2 | 1 | 1.00 | 需要 T-B19 先决定门禁范围 |
| 5 | T-C14 孤立文件中三条未接线原生通道的处理 | 3 | 2 | 2 | 0.75 | 待人类决定接线还是两侧一起删 |
| 6 | T-B12 超时与重试策略表收尾（6 处在途文件的字面量） | 3 | 2 | 2 | 0.75 | 需要 `app_v2`、`setting_v2`、`update_v2`、`ssh_v2` 的在途改动提交 |
| 7 | 请求体缺字段剩余批次（基线 19 条：备份 5、容器镜像 5、`user_v2` 旧实现 2、`ai` 与 `file` 各 1，其余为 `docker_v2` 与 `container_v2` 的重复端点） | 3 | 3 | 2 | 0.50 | 需要备份页与容器页确认参数来源；`docker_v2` 一侧端点归属见 T-B27 |
| 8 | T-B05 信封解包剩余 39 处 | 3 | 3 | 2 | 0.50 | 8 个 api 客户端文件当前由另一会话批量改写 |
| 9 | T-B08 超大 Provider 分离 | 3 | 4 | 2 | 0.38 | 会牵动在途的 Provider 文件 |
| 10 | T-B09 模块清单单一来源 | 3 | 3 | 3 | 0.33 | 需要 `client_module.dart` 的在途改动提交 |
| 11 | T-B06 模型单一来源（同名类型剩余 10 组） | 4 | 3 | 4 | 0.33 | 需要 `common_models.dart`、`app_models.dart`、`monitor_v2.dart`、`setting_v2.dart` 的在途改动提交 |
| 12 | T-B03 Repository 与 Service 职责统一 | 4 | 5 | 4 | 0.20 | 容器与网站两个模块已收口，剩 3 处按配置取客户端的调用需要先定规则 |
| 13 | T-B01 Shell 共享设施上移 | 5 | 5 | 5 | 0.20 | 需要 157 条反向依赖与 100 余处 import 一起改 |
| 14 | T-B15 容器与编排归属 | 3 | 4 | 4 | 0.19 | 待产品决策 |
| 15 | T-B14 原生桥接层反向依赖与写通道分文件 | 4 | 5 | 5 | 0.16 | 15,996 行桥接层，回归风险最高 |

## 阻塞关系

| 前置条件 | 受影响任务 | 当前状态 |
| --- | --- | --- |
| T-A01 处理 165 个在途文件 | T-B01、T-B06、T-B09、T-B12、T-B05 的大部分 | 未解决；这是结构治理的总前置。I-80 期间另一会话正在批量改写 `lib/api/v2/`、`lib/features/*/widgets/` 与壳页面，同一批文件不能提交 |
| `user_v2.dart` 与 `snapshot_models.dart` 的在途改动提交 | 删除旧认证客户端与孤立模型 | 已核实可删，等文件提交 |
| `app_shell_page.dart` 与 `adaptive_shell_navigation_widget.dart` 的在途改动提交 | `lib/widgets` 迁移（本轮已验证步骤后暂停，见 I-80） | 未提交 |
| 仓库配置 `PANEL_BASE_URL` 与 `PANEL_API_KEY` secrets | 手动集成工作流实跑 | 未配置 |
| Docker 与 Container 的 API 归属 | T-B15 | 待产品决策 |
| 三条原生通道的处理决定 | T-C14 | 待人类决定 |

## 建议执行顺序

1. 先做 T-B19、T-C13、T-B16 三项，它们只改门禁或文档，不碰在途文件。
2. 在途文件提交后，按 T-B12、T-B05、T-B06、T-B09 的顺序推进，每完成一项下调对应基线。
3. 结构治理的深水区（T-B01、T-B03、T-B14）放在基线全绿且工作区干净之后。
4. T-B15、T-B17 需要产品口径，先记录不排期。

## 待人类决定

- 165 个在途文件如何分组提交或隔离；其中 `lib/api/v2/` 十余个客户端与 `lib/features/*/widgets/` 正由另一会话批量改写。
- `unit` 门禁是否覆盖 `test/features` 顶层用例（T-B19），以及是否单独建 `features` 目标。
- 文档里「34 个 V2 API 模块」与「33 个功能模块」两种口径是否要在措辞上明确区分。
- 三条未接线原生通道（`onepanel/windows_bridge`、`onepanel/macos_shell`、`onepanel/macos_appearance`）是接线还是两侧一起删。
- `lib/widgets/navigation` 的 3 个组件最终归到 `lib/features/shell/widgets/navigation/` 还是 `lib/shared/widgets/navigation/`。
- `lib/config` 与 `lib/core/config` 合并后的唯一目录。
- `app_store_page.dart` 与 `api_test_page.dart` 是否保留为调试入口。
- iOS、macOS、Windows、Linux 的下载能力是否补齐。
- 是否配置 `PANEL_BASE_URL` 与 `PANEL_API_KEY` secrets。
- Docker 与 Container 的 API 客户端归属。
- 设计稿目录的归属。
