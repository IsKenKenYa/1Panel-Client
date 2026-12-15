import 'package:dio/dio.dart';

/// 网络请求异常基类
abstract class NetworkException implements Exception {
  final String message;
  final RequestOptions? requestOptions;
  final int? statusCode;

  const NetworkException(
    this.message, {
    this.requestOptions,
    this.statusCode,
  });

  @override
  String toString() => 'NetworkException: $message';
}

/// 网络连接异常
class NetworkConnectionException extends NetworkException {
  const NetworkConnectionException(
    super.message, {
    super.requestOptions,
  });
}

/// 当前没有可用服务器连接。
///
/// 取客户端或会话时如果还没有配置服务器就抛出这一种异常，调用方按类型判断即
/// 可，不需要再比对异常文本。抛出位置集中在 `ApiClientManager` 等取客户端的地
/// 方，判断位置集中在仓库与原生通道的错误处理。
class NoServerConfiguredException extends NetworkConnectionException {
  const NoServerConfiguredException() : super('未配置服务器连接');
}

/// HTTP错误异常
class HttpException extends NetworkException {
  const HttpException(
    super.message, {
    super.requestOptions,
    super.statusCode,
  });
}

/// 认证异常
class AuthException extends NetworkException {
  const AuthException(
    super.message, {
    super.requestOptions,
    super.statusCode,
  });
}

/// 服务器异常
class ServerException extends NetworkException {
  const ServerException(
    super.message, {
    super.requestOptions,
    super.statusCode,
  });
}

/// 端点不存在异常
///
/// 1Panel 服务端对不存在的路由返回 HTTP 200 + index.html（SPA 回退页），
/// DioClient 识别到该回退页时抛出此异常，供上层做 legacy 回退或
/// "当前面板版本不支持" 降级提示。
class EndpointNotFoundException extends NetworkException {
  const EndpointNotFoundException(
    super.message, {
    super.requestOptions,
    super.statusCode,
  });
}
