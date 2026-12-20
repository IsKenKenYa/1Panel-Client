import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../services/logger/logger_service.dart';
import '../config/api_constants.dart';
import 'adaptive_json_transformer.dart';
import 'api_envelope.dart';
import 'api_timeout_policy.dart';
import 'auth_failure_diagnostics.dart';
import 'network_exceptions.dart';
import 'browser_connection_policy.dart';
import 'interceptors/auth_interceptor.dart';
import 'interceptors/logging_interceptor.dart';
import 'interceptors/retry_interceptor.dart';
import 'interceptors/business_response_interceptor.dart';
import 'sse/event_stream_adapter.dart';

/// 基于Dio的HTTP客户端 - 支持1Panel API认证
class DioClient {
  static Options get sensitiveOptions => Options(extra: const {
        LoggingInterceptor.sensitiveBody: true,
        RetryInterceptor.disableRetryKey: true,
      });

  final Dio _dio;
  late AuthInterceptor _authInterceptor;

  DioClient({
    String? baseUrl,
    String? apiKey,
    bool allowInsecureTls = false,
  }) : _dio = Dio(_createBaseOptionsStatic(baseUrl)) {
    _authInterceptor = AuthInterceptor(apiKey);
    _dio.transformer = AdaptiveJsonTransformer();
    _configureHttpClient(allowInsecureTls);
    configureEventStreamAdapter(_dio);
    _addInterceptors();
  }

  /// 创建基础配置（静态方法，用于构造函数）
  static BaseOptions _createBaseOptionsStatic(String? baseUrl) {
    if (kIsWeb &&
        baseUrl != null &&
        BrowserConnectionPolicy.issue(baseUrl) != null) {
      throw ArgumentError('A valid HTTP or HTTPS panel URL is required');
    }
    return BaseOptions(
      baseUrl: baseUrl ?? ApiConstants.defaultBaseUrl,
      connectTimeout: ApiTimeoutPolicy.defaultConnect,
      receiveTimeout: ApiTimeoutPolicy.defaultReceive,
      sendTimeout: ApiTimeoutPolicy.defaultSend,
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        if (!kIsWeb) 'User-Agent': ApiConstants.userAgent,
      },
      responseType: ResponseType.json,
      validateStatus: (status) =>
          status != null && status >= 200 && status < 300,
    );
  }

  /// 添加拦截器
  void _addInterceptors() {
    _dio.interceptors.add(_authInterceptor);
    _dio.interceptors.add(BusinessResponseInterceptor());
    _dio.interceptors.add(RetryInterceptor(_dio));
    _dio.interceptors.add(LoggingInterceptor());
  }

  void _configureHttpClient(bool allowInsecureTls) {
    final insecureEnabled = configureHttpClientPool(
      _dio,
      allowInsecureTls: allowInsecureTls,
    );
    if (insecureEnabled) {
      appLogger.wWithPackage('core.network.http', '当前连接允许未受信任的 TLS 证书');
    }
  }

  /// 执行请求并统一处理错误 - 返回完整Response对象
  Future<Response<T>> _executeRequest<T>(
    Future<Response<T>> Function() requestFunction,
  ) async {
    try {
      final response = await requestFunction();
      _throwIfHtmlFallbackPage(response);
      return response;
    } on DioException catch (e) {
      if (CancelToken.isCancel(e)) rethrow;
      throw _convertException(e);
    }
  }

  /// 识别 1Panel 服务端的 SPA 回退页。
  ///
  /// 服务端对不存在的路由返回 HTTP 200 + index.html（content-type 为
  /// text/html），客户端若按 JSON 信封解析会抛出 TypeError 或静默返回脏数据。
  /// 此处仅对 /api/ 前缀、期望 JSON 的请求生效；download() 走独立路径
  /// （文件下载/预览可能合法返回 HTML），不受影响。
  void _throwIfHtmlFallbackPage<T>(Response<T> response) {
    final data = response.data;
    if (data is! String) {
      return;
    }
    final path = response.requestOptions.uri.path;
    if (!path.contains('/api/')) return;
    final contentType = response.headers.value(Headers.contentTypeHeader);
    if (!ApiEnvelope.isHtmlFallback(payload: data, contentType: contentType)) {
      return;
    }
    appLogger.wWithPackage(
      'core.network.http',
      '${LoggingInterceptor.describe(response.requestOptions, status: response.statusCode)} 返回 HTML',
    );
    throw EndpointNotFoundException(
      '当前面板版本不支持该功能',
      requestOptions: response.requestOptions,
      statusCode: response.statusCode,
    );
  }

  /// 转换DioException为自定义异常
  Exception _convertException(DioException e) {
    final statusCode = e.response?.statusCode;
    final sensitive = LoggingInterceptor.isSensitive(e.requestOptions);
    final data = e.response?.data;
    final code = ApiEnvelope.codeOf(data);
    final serverMessage = ApiEnvelope.messageOf(data);
    final fallbackMessage = switch (e.type) {
      DioExceptionType.connectionError => 'Unable to connect to server',
      DioExceptionType.connectionTimeout => 'Connection timed out',
      DioExceptionType.sendTimeout => 'Request send timed out',
      DioExceptionType.receiveTimeout => 'Response timed out',
      DioExceptionType.transformTimeout => 'Response processing timed out',
      DioExceptionType.badCertificate => 'TLS certificate verification failed',
      DioExceptionType.cancel => 'Request cancelled',
      DioExceptionType.badResponse =>
        statusCode != null ? 'HTTP status $statusCode' : 'Invalid server response',
      DioExceptionType.unknown =>
        (!sensitive && e.message?.trim().isNotEmpty == true)
            ? e.message!.trim()
            : 'Unexpected network error',
    };
    final errorMessage =
        !sensitive && serverMessage != null ? serverMessage : fallbackMessage;

    // HTML 回退页 + Map 泛型请求：Dio 在 transform 阶段对 String body 做
    // Map 强转即抛 TypeError（包装为 DioException.unknown 且 response 为
    // null），来不及走 _throwIfHtmlFallbackPage，此处还原为端点不存在语义。
    if (e.type == DioExceptionType.unknown &&
        e.error is TypeError &&
        e.requestOptions.uri.path.contains('/api/')) {
      return EndpointNotFoundException(
        '当前面板版本不支持该功能',
        requestOptions: e.requestOptions,
      );
    }

    final connectionFailure = switch (e.type) {
      DioExceptionType.connectionError => 'Unable to connect to server',
      DioExceptionType.connectionTimeout => 'Connection timed out',
      DioExceptionType.sendTimeout => 'Request send timed out',
      DioExceptionType.receiveTimeout => 'Response timed out',
      DioExceptionType.badCertificate => 'TLS certificate verification failed',
      _ => null,
    };
    if (connectionFailure != null) {
      return NetworkConnectionException(
        'Network connection failed: $connectionFailure',
        requestOptions: e.requestOptions,
      );
    }

    if (code != null && code != ApiEnvelope.successCode && statusCode == 200) {
      return HttpException(
        !sensitive && serverMessage != null
            ? serverMessage
            : '面板拒绝请求 ($code)',
        requestOptions: e.requestOptions,
        statusCode: statusCode,
      );
    }

    if (statusCode == 401) {
      return AuthException(
        AuthFailureDiagnostics.describe(e),
        requestOptions: e.requestOptions,
        statusCode: statusCode,
      );
    }

    if (statusCode != null && statusCode >= 500) {
      return ServerException(
        'Server error ($statusCode): $errorMessage',
        requestOptions: e.requestOptions,
        statusCode: statusCode,
      );
    }

    if (statusCode != null && statusCode >= 400) {
      return HttpException(
        'HTTP error ($statusCode): $errorMessage',
        requestOptions: e.requestOptions,
        statusCode: statusCode,
      );
    }

    return HttpException(
      'Request failed: $errorMessage',
      requestOptions: e.requestOptions,
      statusCode: statusCode,
    );
  }

  /// GET请求 - 返回完整Response对象
  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) {
    return _executeRequest(() => _dio.get<T>(
          path,
          queryParameters: queryParameters,
          options: options,
          cancelToken: cancelToken,
        ));
  }

  /// POST请求 - 返回完整Response对象
  Future<Response<T>> post<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) {
    return _executeRequest(() => _dio.post<T>(
          path,
          data: data,
          queryParameters: queryParameters,
          options: options,
          cancelToken: cancelToken,
        ));
  }

  /// PUT请求 - 返回完整Response对象
  Future<Response<T>> put<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) {
    return _executeRequest(() => _dio.put<T>(
          path,
          data: data,
          queryParameters: queryParameters,
          options: options,
          cancelToken: cancelToken,
        ));
  }

  /// DELETE请求 - 返回完整Response对象
  Future<Response<T>> delete<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) {
    return _executeRequest(() => _dio.delete<T>(
          path,
          data: data,
          queryParameters: queryParameters,
          options: options,
          cancelToken: cancelToken,
        ));
  }

  /// PATCH请求 - 返回完整Response对象
  Future<Response<T>> patch<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) {
    return _executeRequest(() => _dio.patch<T>(
          path,
          data: data,
          queryParameters: queryParameters,
          options: options,
          cancelToken: cancelToken,
        ));
  }

  /// 文件上传
  Future<Response<T>> upload<T>(
    String path,
    FormData formData, {
    ProgressCallback? onSendProgress,
    Options? options,
    CancelToken? cancelToken,
  }) {
    return _executeRequest(() => _dio.post<T>(
          path,
          data: formData,
          options: options,
          cancelToken: cancelToken,
          onSendProgress: onSendProgress,
        ));
  }

  /// 文件下载
  Future<Response> download(
    String urlPath,
    String savePath, {
    ProgressCallback? onReceiveProgress,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    try {
      return await _dio.download(
        urlPath,
        savePath,
        onReceiveProgress: onReceiveProgress,
        options: options,
        cancelToken: cancelToken,
      );
    } on DioException catch (e) {
      if (CancelToken.isCancel(e)) rethrow;
      throw _convertException(e);
    }
  }

  /// 更新认证信息
  void updateAuth(String? apiKey) {
    _authInterceptor.updateApiKey(apiKey);
  }

  /// 关闭底层连接池。
  void close({bool force = false}) => _dio.close(force: force);

  /// 获取Dio实例（用于高级用法）
  Dio get dio => _dio;
}
