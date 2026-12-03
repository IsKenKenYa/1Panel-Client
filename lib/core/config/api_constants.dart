/// 1Panel API常量配置
class ApiConstants {
  // API版本配置 - 1Panel使用 /api/v2 路径前缀
  static const String apiVersion = 'v2';
  static const String apiPrefix = '/api/v2';

  // 默认服务器配置
  static const String defaultBaseUrl = 'http://localhost:10086';

  // 调试模式
  static const bool isDebugMode = true;

  // 网络配置
  static const int connectTimeout = 8; // 秒
  static const int receiveTimeout = 8; // 秒
  static const int sendTimeout = 8; // 秒

  // 重试配置
  static const int maxRetryAttempts = 3;
  static const Duration retryDelay = Duration(seconds: 1);

  // 应用信息
  static const String appName = '1Panel Flutter App';
  static const String appVersion = '1.0.0';
  static const String userAgent = '1Panel-Flutter-App/1.0.0';

  // API路径构建
  static String buildApiPath(String endpoint) {
    return '$apiPrefix$endpoint';
  }

  // 请求签名使用 HMAC-SHA256，消息为 authPrefix:timestamp。
  static const String authHeaderToken = '1Panel-Token';
  static const String authHeaderTimestamp = '1Panel-Timestamp';
  static const String authPrefix = '1panel';
}
