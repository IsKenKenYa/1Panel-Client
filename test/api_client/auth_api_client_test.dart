import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/core/network/dio_client.dart';
import 'package:onepanel_client/core/network/panel_session_client.dart';

import '../core/test_config_manager.dart';
import '../test_env_config.dart';

void main() {
  final dotEnv = TestEnvConfig.loadDotEnv();
  final liveSkip = TestEnvConfig.skipLiveTests(dotEnv);
  late DioClient client;
  bool hasApiKey = false;

  setUpAll(() async {
    await TestEnvironment.initialize();
    hasApiKey = TestEnvironment.apiKey.isNotEmpty &&
        TestEnvironment.apiKey != 'your_api_key_here';

    if (hasApiKey) {
      client = DioClient(
        baseUrl: TestEnvironment.baseUrl,
        apiKey: TestEnvironment.apiKey,
      );
    }
  });

  group('Auth API客户端测试', () {
    bool isSecureLoginHtml(dynamic payload) {
      return payload is String &&
          payload.contains('Access Temporarily Unavailable') &&
          payload.contains('1pctl user-info');
    }

    test('GET /core/auth/captcha 应该返回可解析验证码结构', skip: liveSkip, () async {
      final rawResponse = await client.dio.get('/api/v2/core/auth/captcha');
      final session = PanelSessionClient(baseUrl: TestEnvironment.baseUrl);
      addTearDown(session.close);

      if (isSecureLoginHtml(rawResponse.data)) {
        await expectLater(
          session.fetchCaptcha(),
          throwsA(isA<PanelSessionException>()),
        );
        return;
      }

      final captcha = await session.fetchCaptcha();
      expect(captcha, isNotNull);
      final parsed = captcha!;
      expect(
        parsed.base64 != null ||
            parsed.imagePath != null ||
            parsed.captchaId != null,
        isTrue,
      );
    });
  });
}
