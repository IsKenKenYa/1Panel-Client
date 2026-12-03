# 重复函数清单

> 记录日期：2026-12-03（迭代 I-67 建立，I-68 调整判定阈值）
> 守卫：`test/scripts/check_duplicate_functions.dart`，基线 `test/scripts/duplicate_function_baseline.txt`
> 复现命令：`dart run test/scripts/check_duplicate_functions.dart`

## 判定方式

在 `lib/` 的 Dart 文件里找出带方法体的函数，把方法体压成单行（去掉空白与行内注释），统计**方法体内部**的语句数（切掉签名里的第一个 `{` 之前的部分），只有三条及以上语句的函数才参与统计。同一个函数名在多个文件里出现完全相同的函数体时算一组重复。框架固定方法（`initState`、`dispose`、`build`、`toJson`、`fromJson`、`props`、`toString`、`didUpdateWidget`、`didChangeDependencies`、`createState`）按名字排除。

设三条语句的下限，是因为一两句的简单 setter（例如 `_searchQuery = value; notifyListeners();`）在多处出现时，提取共享层的成本高于收益：为两个赋值写一个基类只会把耦合扩大。真实收益出现在「多条语句、同一业务规则」的函数上。

这项检查只覆盖逐字符相同的函数体。语义相同但写法不同的重复发现不了，因此它的作用是防止重复继续增长，不能当作「已无重复」的证明。

## 现有 4 组

| 函数 | 组内文件数 | 出现位置 | 判定 |
| --- | --- | --- | --- |
| `initialize` | 3 | 运行态三个 PHP Provider（扩展、配置、Supervisor） | 初始化流程相同，适合模板方法或共享基类 |
| `_selectModule` | 3 | 桌面壳三处（通用壳、macOS 内容页、Windows 内容页） | 壳内容页合并（T-B10）时一并处理 |
| `_channelLabel` | 2 | 路由配置页与设置页反馈中心 | 渠道枚举到文案的映射，适合放进渠道定义处 |
| `loadPhpContainerConfig` | 2 | `container_v2` 与 `runtime_v2` | 两个客户端之间的同名方法，归属问题未定 |

基线文件记录 4 条，合计 10 处实现。

## 不纳入的类别

| 类别 | 例子 | 理由 |
| --- | --- | --- |
| 框架固定方法 | `initState`、`dispose`、`build`、`toJson` | 每个类都必须有，无法合并 |
| 一两句的简单设置方法 | `updateSearchQuery`、`updateGroupFilter`、`updateKeyword` | 提取共享层的成本高于收益，且会把无关 Provider 耦合起来 |
| 懒加载 API 的一行取值 | `_ensureApi`、`_ensureWebsiteApi` | 同上；如果将来仓库基类成型，可随之统一 |
| 同名不同体 | 不同层次里的 `clearError` | 语义不同，按同名校验会误报 |

## 处理优先级

| 优先级 | 组 | 处理方式 |
| --- | --- | --- |
| 中 | `initialize` | 运行态三个 PHP Provider 抽公共初始化流程，依赖状态协议统一 |
| 中 | `_selectModule` | 与壳内容页合并（T-B10）一起处理 |
| 低 | `_channelLabel` | 把映射放进渠道定义处，触及两个文件 |
| 待决策 | `loadPhpContainerConfig` | 依赖 `container_v2` 与 `docker_v2` 的客户归属 |

## 已处理

| 迭代 | 组 | 处理方式 |
| --- | --- | --- |
| I-65 | `_getFileIcon`、`_getFileIconColor`、`_formatFileSize` | 文件模块收进 `file_type_icon.dart` 与 `formatBytes` |
| I-66 | `_localizedHealthLabel` | 网站模块收进 `certificate_health_label.dart` |
| I-69 | `_onStrategyChanged`、`_toggleSelectionMode` | 防火墙三个页签收进 `FirewallRuleTabSelectionMixin` |

## 维护规则

1. 基线只允许下调。数量下降时脚本会提示同步下调。
2. 新增重复会被直接拦下：要么提取共享实现，要么在基线里登记并写清原因。
3. 登记基线前先确认两处实现确实服务于同一语义。名字相同但语义不同的函数不登记，改为改名或说明差异。
