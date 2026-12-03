# 错误文案呈现清单

> 记录日期：2026-12-04（迭代 I-83）
> 检查：`test/scripts/check_raw_error_strings.dart`，基线 `test/scripts/raw_error_strings_baseline.txt`
> 权威实现：`lib/core/utils/error_message_utils.dart`

## 这条规则解决什么

界面要展示失败原因时，需要一段人能读懂、长度受控的文案。仓库里有两种写法：

| 写法 | 结果 |
| --- | --- |
| `_error = e.toString()` | 把 `Exception: DioException [connection timeout]...` 这类原始文本原样显示，长度可达几百字，网络错误类型信息全丢失 |
| `_error = ErrorMessageUtils.userFacingMessage(e)` | 先按异常类型翻译（`DioException`、`NetworkException` 各有对应文案），再去掉 `Exception: ` 前缀，最后按 120 字截断 |

`AGENTS.md`「用户反馈规范」要求展示层经 `ErrorMessageUtils` 处理，因此第二种是标准写法。

## 判定范围

脚本只认「字段赋值」这一种形态：字段名以 `_` 开头、以 `error` 结尾，右侧直接调用 `.toString()`。

```dart
_error = e.toString();          // 命中
_submitError = error.toString(); // 命中
final errorMsg = e.toString();   // 不命中，局部变量
```

局部变量不在范围内，因为有些位置需要原始文本来判断状态，例如下载取消判断 `errorMsg.contains('cancelled')`。

## 当前状态

| 范围 | 存量 | 说明 |
| --- | --- | --- |
| `lib/features/files` | 0 | I-83 全部改为 `userFacingMessage`，共 13 处 |
| `lib/features/databases` | 0 | I-84 全部改为 `userFacingMessage`，共 11 处 |
| `lib/features/vm` | 0 | I-85 全部改为 `userFacingMessage`，共 5 处 |
| `lib/features/websites` | 0 | I-86 全部改为 `userFacingMessage`，共 6 处 |
| `settings`、`containers`、`group`、`security`、`toolbox` | 0 | I-87 五个模块共 9 处改完 |
| `lib/features/ai` 的 Provider | 0 | I-88 两个 Provider 共 9 处改完 |
| `lib/features/ai` 的页面 | 5 处、5 个文件 | 这 5 个页面当前带在途改动，等提交后处理 |
| `lib/api/v2`、`lib/core` | 不在判定范围 | 这些层次不直接展示给用户 |

剩余 5 处的分布：

| 模块 | 文件数 | 处数 |
| --- | --- | --- |
| `ai` | 5 | 5 |

## 迁移一个模块的步骤

1. 逐个把字段赋值右侧换成 `ErrorMessageUtils.userFacingMessage(异常)`，并补上 `import 'package:onepanel_client/core/utils/error_message_utils.dart';`。
2. 跑该模块的测试，确认错误提示用例仍然通过（部分用例断言错误文本，需要同步改成断言文案存在）。
3. 从基线文件删掉该模块各行，脚本会提示「数量下降，建议同步下调基线」。
4. 更新本文件「当前状态」与「剩余分布」两张表。

## 反向验证

I-83 加守卫时临时把 `mounts_page.dart` 与 `snapshot_page.dart` 各改回一处 `e.toString()`，脚本都按「没有登记基线」退出 1，确认能拦住新增。

## 已知局限

- 判定只看赋值形态。把原始文本塞进 `SnackBarUtils.showError(context, e.toString())` 这类调用参数里的写法，脚本发现不了，需要人工阅读。
- 基线文件里 `lib/api/v2` 的 raw 调用不在范围内，若将来有接口客户端把异常文本直接传给界面，需要人工处理。
- 错误文案的语言由 `ErrorMessageUtils` 决定，目前是中文与英文的固定短语，没有跟随 `AppLocalizations` 切换。
