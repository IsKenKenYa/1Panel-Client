/// 写通道统一返回结构：成功 `{success: true}`，失败 `{success: false, error: String}`。
Map<String, dynamic> writeOk() => {'success': true};

Map<String, dynamic> writeError(Object error) =>
    {'success': false, 'error': error.toString()};

/// 将 dynamic 类型的 id 安全转换为 int（支持 int 和 String 输入）。
int writeInt(dynamic value) {
  if (value is int) return value;
  if (value is String) return int.parse(value);
  return int.parse(value.toString());
}
