/// 1Panel API常量配置
class ApiConstants {
  // API版本配置 - 1Panel使用 /api/v2 路径前缀
  static const String apiPrefix = '/api/v2';

  // 默认服务器配置
  static const String defaultBaseUrl = 'http://localhost:10086';

  // 应用信息
  static const String userAgent = 'KenPanel';

  // API路径构建
  static String buildApiPath(String endpoint) {
    return '$apiPrefix$endpoint';
  }

  // 请求签名使用 HMAC-SHA256，消息为 authPrefix:timestamp。
  static const String authHeaderToken = '1Panel-Token';
  static const String authHeaderTimestamp = '1Panel-Timestamp';
  static const String authPrefix = '1panel';
}
