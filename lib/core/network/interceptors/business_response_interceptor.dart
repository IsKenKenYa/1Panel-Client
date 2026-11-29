import 'package:dio/dio.dart';
import '../api_envelope.dart';
import 'logging_interceptor.dart';

/// 业务响应拦截器
/// 检查响应体中的code字段，如果不是200则抛出异常
class BusinessResponseInterceptor extends Interceptor {
  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    final code = ApiEnvelope.codeOf(response.data);
    if (code != null && code != ApiEnvelope.successCode) {
      final serverMessage = ApiEnvelope.messageOf(response.data);
      final message = LoggingInterceptor.isSensitive(response.requestOptions)
          ? '服务器拒绝请求 ($code)'
          : serverMessage ?? '未知错误';
      final exception = DioException(
        requestOptions: response.requestOptions,
        response: response,
        type: DioExceptionType.badResponse,
        message: message,
      );
      handler.reject(exception, true);
      return;
    }
    super.onResponse(response, handler);
  }
}
