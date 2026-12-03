# 重复函数清单

> 记录日期：2026-12-03（迭代 I-67）
> 守卫：`test/scripts/check_duplicate_functions.dart`，基线 `test/scripts/duplicate_function_baseline.txt`
> 复现命令：`dart run test/scripts/check_duplicate_functions.dart`

## 判定方式

在 `lib/` 的 Dart 文件里找出带方法体的函数，把方法体压成单行（去掉空白与行内注释），要求至少包含三条语句才参与统计。同一个函数名在多个文件里出现完全相同的函数体时算一组重复。框架固定方法（`initState`、`dispose`、`build`、`toJson`、`fromJson`、`props`、`toString` 等）不参与判定。

这项检查只覆盖逐字符相同的函数体。语义相同但写法不同的重复发现不了，因此它的作用是防止重复继续增长，不能当作「已无重复」的证明。

## 现有 14 组

| 函数 | 组内文件数 | 出现位置 | 判定 |
| --- | --- | --- | --- |
| `updateSearchQuery` | 6 | 主机资产、计划任务、脚本库、AI MCP、命令、备份账户六个 Provider | 同一套「设置关键字并刷新」逻辑，适合提到共享基类 |
| `updateGroupFilter` | 3 | 主机资产、计划任务、脚本库 Provider | 同上，配合分组筛选 |
| `updateKeyword` | 4 | 运行态三个 PHP Provider 与 SSH 日志 Provider | 与 `updateSearchQuery` 语义相近，收敛时一并处理 |
| `_ensureApi` | 4 | 网站模块两个 service 与两个仓库 | 懒加载 API 客户端的同一写法，可由仓库基类提供 |
| `_ensureWebsiteApi` | 2 | 网站仓库与网站 SSL 仓库 | 同上 |
| `clearError` | 3 | 设置、监控、网站 Provider | 各自维护错误字段的重置逻辑，需先统一状态协议 |
| `initialize` | 3 | 运行态三个 PHP Provider | 初始化流程相同，适合模板方法 |
| `_selectModule` | 3 | 桌面壳三处（通用壳、macOS 内容页、Windows 内容页） | 壳内容页合并（T-B10）时一并处理 |
| `_onStrategyChanged` | 3 | 防火墙三个标签页 | 三个标签页结构相同，适合共享控制器 |
| `_toggleSelectionMode` | 3 | 防火墙三个标签页 | 同上 |
| `_channelLabel` | 2 | 路由配置页与设置页反馈中心 | 渠道枚举到文案的映射，适合放进渠道定义处 |
| `_isEnabled` | 2 | 设置页与系统设置页 | 开关读取逻辑相同 |
| `_buildStandaloneProvider` | 2 | 系统设置页与终端设置页 | 页面级 Provider 构造，适合共享工厂 |
| `loadPhpContainerConfig` | 2 | `container_v2` 与 `runtime_v2` | 两个客户端之间的同名方法，归属问题未定 |

基线文件当前记录 14 条，合计 42 处实现。

## 处理建议

| 优先级 | 组 | 处理方式 |
| --- | --- | --- |
| 高 | `updateSearchQuery`、`updateGroupFilter`、`updateKeyword` | 引入一个带搜索与分组状态的通知者基类，13 处实现合成一处 |
| 高 | `_ensureApi`、`_ensureWebsiteApi` | 在仓库基类里提供懒加载 API 的方法 |
| 中 | `_onStrategyChanged`、`_toggleSelectionMode` | 防火墙三个标签页共享一个选择模式控制器 |
| 中 | `_selectModule` | 与壳内容页合并一起处理 |
| 中 | `clearError`、`initialize` | 依赖状态协议统一，排在状态层治理之后 |
| 低 | `_channelLabel`、`_isEnabled`、`_buildStandaloneProvider` | 单独提取即可，触及文件少 |
| 待决策 | `loadPhpContainerConfig` | 依赖 `container_v2` 与 `docker_v2` 的客户归属 |

这些提取都属于「同一语义只保留一种实现」的收口，但会牵动 Provider 的继承关系或页面结构，需要每批单独做并配合测试，不适合一次全部改完。

## 维护规则

1. 基线只允许下调。数量下降时脚本会提示同步下调。
2. 新增重复会被直接拦下：要么提取共享实现，要么在基线里登记并写清原因。
3. 登记基线前先确认两处实现确实服务于同一语义。名字相同但语义不同的函数不登记，改为改名或说明差异。
