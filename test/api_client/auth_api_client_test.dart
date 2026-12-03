import 'package:flutter/foundation.dart';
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

    test('GET /core/auth/demo 应该返回演示模式结构', skip: liveSkip, () async {
      dynamic rawResponse;
      dynamic response;
      try {
        rawResponse = await client.dio.get('/api/v2/core/auth/demo');
        response = await api.checkDemoMode();
      } catch (e) {
        if (e.toString().contains('不支持') ||
            e.toString().contains('用户未登录') ||
            e.toString().contains('当前会话已过期')) {
          debugPrint('⚠️  跳过: 当前面板状态不支持该端点（${e.toString().split('\n').first}）');
          return;
        }
        rethrow;
      }

      expect(response.statusCode, equals(200));
      expect(response.data, isNotNull);
      if (isSecureLoginHtml(rawResponse.data)) {
        expect(response.data, isEmpty);
      } else {
        final data = response.data as Map<String, dynamic>;
        expect(
          data.containsKey('demo') ||
              data.containsKey('isDemo') ||
              data.containsKey('message'),
          isTrue,
        );
      }
    });

    test('GET /core/auth/issafety 应该返回安全状态结构', skip: liveSkip, () async {
      dynamic rawResponse;
      dynamic response;
      try {
        rawResponse = await client.dio.get('/api/v2/core/auth/issafety');
        response = await api.getSafetyStatus();
      } catch (e) {
        if (e.toString().contains('不支持') ||
            e.toString().contains('用户未登录') ||
            e.toString().contains('当前会话已过期')) {
          debugPrint('⚠️  跳过: 当前面板状态不支持该端点（${e.toString().split('\n').first}）');
          return;
        }
        rethrow;
      }

      expect(response.statusCode, equals(200));
      expect(response.data, isNotNull);
      if (isSecureLoginHtml(rawResponse.data)) {
        expect(response.data, isEmpty);
      } else {
        final data = response.data as Map<String, dynamic>;
        expect(
          data.containsKey('issafety') ||
              data.containsKey('isSafety') ||
              data.containsKey('message'),
          isTrue,
        );
      }
    });

    test('GET /core/auth/language 应该返回非空语言值', skip: liveSkip, () async {
      dynamic rawResponse;
      dynamic response;
      try {
        rawResponse = await client.dio.get('/api/v2/core/auth/language');
        response = await api.getSystemLanguage();
      } catch (e) {
        if (e.toString().contains('不支持') ||
            e.toString().contains('用户未登录') ||
            e.toString().contains('当前会话已过期')) {
          debugPrint('⚠️  跳过: 当前面板状态不支持该端点（${e.toString().split('\n').first}）');
          return;
        }
        rethrow;
      }

      expect(response.statusCode, equals(200));
      expect(response.data, isNotNull);
      if (isSecureLoginHtml(rawResponse.data)) {
        expect(response.data, isEmpty);
      } else {
        expect(response.data, isNotEmpty);
      }
    });

    test('GET /core/auth/setting 应该返回登录设置结构', skip: liveSkip, () async {
      dynamic response;
      try {
        response = await api.getLoginSettings();
      } catch (e) {
        if (e.toString().contains('不支持') ||
            e.toString().contains('用户未登录') ||
            e.toString().contains('当前会话已过期')) {
          debugPrint('⚠️  跳过: 当前面板状态不支持该端点（${e.toString().split('\n').first}）');
          return;
        }
        rethrow;
      }

      expect(response.statusCode, equals(200));
      expect(response.data, isNotNull);
      final data = response.data as Map<String, dynamic>;
      expect(
        data.containsKey('captcha') ||
            data.containsKey('needCaptcha') ||
            data.containsKey('mfa') ||
            data.containsKey('panelName') ||
            data.containsKey('title') ||
            data.containsKey('logo'),
        isTrue,
      );
    });
  });
}
