# 重复函数清单

> 记录日期：2026-12-03（迭代 I-67 建立，I-68 调整判定阈值）
> 守卫：`test/scripts/check_duplicate_functions.dart`，基线 `test/scripts/duplicate_function_baseline.txt`
> 复现命令：`dart run test/scripts/check_duplicate_functions.dart`

## 判定方式

在 `lib/` 的 Dart 文件里找出带方法体的函数，把方法体压成单行（去掉空白与行内注释），统计**方法体内部**的语句数（切掉签名里的第一个 `{` 之前的部分），只有三条及以上语句的函数才参与统计。同一个函数名在多个文件里出现完全相同的函数体时算一组重复。框架固定方法（`initState`、`dispose`、`build`、`toJson`、`fromJson`、`props`、`toString`、`didUpdateWidget`、`didChangeDependencies`、`createState`）按名字排除。

设三条语句的下限，是因为一两句的简单 setter（例如 `_searchQuery = value; notifyListeners();`）在多处出现时，提取共享层的成本高于收益：为两个赋值写一个基类只会把耦合扩大。真实收益出现在「多条语句、同一业务规则」的函数上。

这项检查只覆盖逐字符相同的函数体。语义相同但写法不同的重复发现不了，因此它的作用是防止重复继续增长，不能当作「已无重复」的证明。

## 现有 2 组

| 函数 | 组内文件数 | 出现位置 | 判定 |
| --- | --- | --- | --- |
| `_selectModule` | 3 | 桌面壳三处（通用壳、macOS 内容页、Windows 内容页） | 壳内容页合并（T-B10）时一并处理 |
| `loadPhpContainerConfig` | 2 | `container_v2` 与 `runtime_v2` | 两个客户端之间的同名方法，归属问题未定 |

基线文件记录 2 条，合计 5 处实现。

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
| 中 | `_selectModule` | 与壳内容页合并（T-B10）一起处理 |
| 待决策 | `loadPhpContainerConfig` | 依赖 `container_v2` 与 `docker_v2` 的客户归属 |

## 已处理

| 迭代 | 组 | 处理方式 |
| --- | --- | --- |
| I-65 | `_getFileIcon`、`_getFileIconColor`、`_formatFileSize` | 文件模块收进 `file_type_icon.dart` 与 `formatBytes` |
| I-66 | `_localizedHealthLabel` | 网站模块收进 `certificate_health_label.dart` |
| I-69 | `_onStrategyChanged`、`_toggleSelectionMode` | 防火墙三个页签收进 `FirewallRuleTabSelectionMixin` |
| I-70 | `_channelLabel` | 发布通道文案收进 `core/config/release_channel_label.dart` |
| I-71 | `initialize` | 运行态三个 PHP Provider 收进 `RuntimeManageArgsProvider` |

## 维护规则

1. 基线只允许下调。数量下降时脚本会提示同步下调。
2. 新增重复会被直接拦下：要么提取共享实现，要么在基线里登记并写清原因。
3. 登记基线前先确认两处实现确实服务于同一语义。名字相同但语义不同的函数不登记，改为改名或说明差异。
4. 逐字符判定只看得出字面相同的函数。写法不同但结构相同的重复（字段名不同、调用不同）用 `architecture-review-20261203/near_dup_scan.py` 扫一遍：它把字符串字面量、数字与标识符归一后再分组，输出近似重复的候选与所在文件。I-81 用它找出了编排模块五个 Provider 的同构状态流转。这个脚本只用于发现候选，不进入门禁。
