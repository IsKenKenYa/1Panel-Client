import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/api/v2/auth_v2.dart';
import 'package:onepanel_client/core/network/dio_client.dart';

import '../core/test_config_manager.dart';
import '../test_env_config.dart';

void main() {
  final dotEnv = TestEnvConfig.loadDotEnv();
  final liveSkip = TestEnvConfig.skipLiveTests(dotEnv);
  late DioClient client;
  late AuthV2Api api;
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
      api = AuthV2Api(client);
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
      final response = await api.getCaptcha();

      expect(response.statusCode, equals(200));
      if (isSecureLoginHtml(rawResponse.data)) {
        expect(response.data, isNull);
      } else {
        expect(response.data, isNotNull);
        expect(
          response.data?.base64 != null ||
              response.data?.imagePath != null ||
              response.data?.captchaId != null,
          isTrue,
        );
      }
    });
  });
}
