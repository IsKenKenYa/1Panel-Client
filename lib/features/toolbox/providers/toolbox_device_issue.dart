/// 工具箱设备页的输入校验失败原因。
///
/// Provider 校验不通过时把原因放进这个枚举，页面据此显示本地化文案；接口失败
/// 之类的运行期错误继续走 `error` 字段。以前这些原因用 `'dns-empty'`、
/// `'password-mismatch'` 这类字符串在 Provider 与页面之间传递，改一个字两边就
/// 对不上。
enum ToolboxDeviceIssue {
  /// DNS 为空。
  dnsEmpty,

  /// 交换分区路径为空。
  swapPathEmpty,

  /// 密码输入为空。
  passwordEmpty,

  /// 新密码长度不足。
  passwordTooShort,

  /// 两次输入的新密码不一致。
  passwordMismatch,
}
