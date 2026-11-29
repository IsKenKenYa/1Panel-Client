/// 1Panel API 响应信封的统一解析入口。
///
/// 服务端统一返回 `{code, message, data}`；路由不存在时返回 HTTP 200 的
/// HTML 回退页。业务成功码、`data` 解包与 HTML 回退识别集中在此，
/// 供 `DioClient`、业务响应拦截器、会话客户端与 `ApiResponseParser` 共用。
abstract final class ApiEnvelope {
  const ApiEnvelope._();

  static const int successCode = 200;

  /// 判断响应体是否为服务端 SPA 回退页。
  ///
  /// 仅当响应体是字符串时生效：正文以 `<!doctype html` / `<html` 开头，
  /// 或响应头声明 `text/html`。
  static bool isHtmlFallback({required dynamic payload, String? contentType}) {
    if (payload is! String) {
      return false;
    }
    final trimmed = payload.trimLeft();
    final head = trimmed
        .substring(0, trimmed.length < 15 ? trimmed.length : 15)
        .toLowerCase();
    if (head.startsWith('<!doctype html') || head.startsWith('<html')) {
      return true;
    }
    return contentType?.toLowerCase().contains('text/html') ?? false;
  }

  /// 读取信封中的业务码；非整数时返回 null。
  static int? codeOf(dynamic payload) {
    if (payload is! Map) {
      return null;
    }
    final code = payload['code'];
    return code is int ? code : null;
  }

  /// 读取信封中去除首尾空白的 `message`；缺失或为空时返回 null。
  static String? messageOf(dynamic payload) {
    if (payload is! Map) {
      return null;
    }
    final message = payload['message'];
    if (message is! String) {
      return null;
    }
    final trimmed = message.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  /// 解开 `{data: ...}` 信封；没有 `data` 键时原样返回。
  static dynamic unwrap(dynamic payload) {
    if (payload is Map && payload.containsKey('data')) {
      return payload['data'];
    }
    return payload;
  }
}
