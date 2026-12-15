import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/core/network/api_envelope.dart';

void main() {
  group('ApiEnvelope', () {
    test('解开 data 信封并保留无信封负载', () {
      expect(
        ApiEnvelope.unwrap(<String, dynamic>{
          'code': 200,
          'message': '',
          'data': <String, dynamic>{'name': 'demo'},
        }),
        <String, dynamic>{'name': 'demo'},
      );
      expect(
        ApiEnvelope.unwrap(<String, dynamic>{'code': 200}),
        <String, dynamic>{'code': 200},
      );
      const list = <int>[1, 2, 3];
      expect(ApiEnvelope.unwrap(list), list);
    });

    test('只接受整数业务码并读取非空消息', () {
      expect(
        ApiEnvelope.codeOf(<String, dynamic>{'code': 401}),
        401,
      );
      expect(
        ApiEnvelope.codeOf(<String, dynamic>{'code': '401'}),
        isNull,
      );
      expect(ApiEnvelope.codeOf(const <String>[]), isNull);

      expect(
        ApiEnvelope.messageOf(<String, dynamic>{'message': '  ErrAuth  '}),
        'ErrAuth',
      );
      expect(
        ApiEnvelope.messageOf(<String, dynamic>{'message': '   '}),
        isNull,
      );
      expect(
        ApiEnvelope.messageOf(<String, dynamic>{'message': 42}),
        isNull,
      );
    });

    test('识别 HTML 回退页与 text/html 响应头', () {
      expect(
        ApiEnvelope.isHtmlFallback(payload: '<!DOCTYPE html><html></html>'),
        isTrue,
      );
      expect(
        ApiEnvelope.isHtmlFallback(payload: '  <html><body>index</body></html>'),
        isTrue,
      );
      expect(
        ApiEnvelope.isHtmlFallback(payload: '{"code":200}'),
        isFalse,
      );
      expect(
        ApiEnvelope.isHtmlFallback(
          payload: '{"code":200}',
          contentType: 'text/html; charset=utf-8',
        ),
        isTrue,
      );
      expect(
        ApiEnvelope.isHtmlFallback(
          payload: const <String, dynamic>{'code': 200},
          contentType: 'text/html',
        ),
        isFalse,
      );
    });
  });
}
