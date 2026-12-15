import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/core/network/request_cancel.dart';

void main() {
  group('isRequestCancelled', () {
    test('取消令牌取消后的请求判定为取消', () {
      final token = CancelToken();
      final error = DioException(
        requestOptions: RequestOptions(path: '/files/download'),
        type: DioExceptionType.cancel,
        error: token.cancelError,
      );
      expect(isRequestCancelled(error), isTrue);
    });

    test('连接失败不判定为取消', () {
      final error = DioException(
        requestOptions: RequestOptions(path: '/files/download'),
        type: DioExceptionType.connectionError,
      );
      expect(isRequestCancelled(error), isFalse);
    });

    test('普通异常不判定为取消', () {
      expect(isRequestCancelled(StateError('boom')), isFalse);
      expect(isRequestCancelled(Exception('cancelled by user')), isFalse);
    });
  });
}
