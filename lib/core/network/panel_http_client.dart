import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:onepanel_client/core/network/api_timeout_policy.dart';
import 'package:onepanel_client/core/network/browser_connection_policy.dart';
import 'package:onepanel_client/core/services/logger/logger_service.dart';

/// 面向多面板适配器的统一 HTTP 客户端构造与 Dio 异常映射。
///
/// 所有非 1Panel 面板适配器（DPanel 及后续面板）统一通过本工具创建 Dio 实例，
/// 复用 Web 连接策略校验、统一超时、自签名 TLS 配置与网络异常文案转换。
abstract final class PanelHttpClient {
  static const Duration defaultConnectTimeout =
      ApiTimeoutPolicy.externalPanelConnect;
  static const Duration defaultReceiveTimeout =
      ApiTimeoutPolicy.externalPanelReceive;
  static const Duration defaultSendTimeout =
      ApiTimeoutPolicy.externalPanelSend;

  static Dio create({
    required String baseUrl,
    required bool allowInsecureTls,
    required String logPackage,
    Map<String, dynamic> headers = const {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    },
    Duration connectTimeout = defaultConnectTimeout,
    Duration receiveTimeout = defaultReceiveTimeout,
    Duration sendTimeout = defaultSendTimeout,
  }) {
    if (kIsWeb && BrowserConnectionPolicy.issue(baseUrl) != null) {
      throw ArgumentError('需要有效的 HTTP 或 HTTPS 面板地址');
    }
    final dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: connectTimeout,
        receiveTimeout: receiveTimeout,
        sendTimeout: sendTimeout,
        headers: headers,
        responseType: ResponseType.json,
      ),
    );
    if (allowInsecureTls && !kIsWeb) {
      try {
        (dio.httpClientAdapter as dynamic).onHttpClientCreate =
            (dynamic httpClient) {
              httpClient.badCertificateCallback =
                  (dynamic cert, String host, int port) => true;
              return httpClient;
            };
        appLogger.wWithPackage(logPackage, '当前连接允许未受信任的 TLS 证书');
      } catch (_) {
        appLogger.wWithPackage(logPackage, '当前 HTTP 适配器无法应用 TLS 证书设置');
      }
    }
    return dio;
  }

  static bool isNetworkError(DioException e) =>
      e.type == DioExceptionType.connectionError ||
      e.type == DioExceptionType.connectionTimeout ||
      e.type == DioExceptionType.sendTimeout ||
      e.type == DioExceptionType.receiveTimeout;

  static String describeDioError(
    DioException e, {
    String? Function(dynamic body)? extractMessage,
  }) {
    final extracted = extractMessage?.call(e.response?.data);
    if (extracted != null && extracted.trim().isNotEmpty) {
      return extracted.trim();
    }
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return 'Connection timeout';
      case DioExceptionType.connectionError:
        return 'Cannot connect to server';
      case DioExceptionType.badCertificate:
        return 'TLS certificate verification failed';
      case DioExceptionType.badResponse:
        final status = e.response?.statusCode;
        if (status == 401) return 'Authentication failed';
        return 'Server error ($status)';
      default:
        return e.message ?? 'Connection failed';
    }
  }
}
