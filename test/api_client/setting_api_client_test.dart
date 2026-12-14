import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/api/v2/setting_v2.dart';
import 'package:onepanel_client/core/config/api_constants.dart';
import 'package:onepanel_client/core/network/dio_client.dart';
import 'package:onepanel_client/core/network/panel_session_client.dart';
import 'package:onepanel_client/core/services/logger/logger_service.dart';
import 'package:onepanel_client/data/models/setting_models.dart';

import '../api_client_test_base.dart';
import '../core/test_config_manager.dart';

const String _pkg = 'test.api_client.setting';

String _prettyJson(Object? data) {
  try {
    return const JsonEncoder.withIndent('  ').convert(data);
  } catch (_) {
    return data?.toString() ?? '';
  }
}

void _logSection(String title,
    {String? method, String? path, Object? request, Object? response}) {
  appLogger.dWithPackage(_pkg, '========================================');
  appLogger.dWithPackage(_pkg, title);
  if (method != null && path != null) {
    appLogger.dWithPackage(_pkg, 'Request: $method $path');
  }
  if (request != null) {
    appLogger.dWithPackage(_pkg, 'RequestBody: ${_prettyJson(request)}');
  }
  if (response != null) {
    appLogger.dWithPackage(_pkg, 'Response: ${_prettyJson(response)}');
  }
  appLogger.dWithPackage(_pkg, '========================================');
}

Future<Response<dynamic>> _rawGet(DioClient client, String path) {
  return client.get<dynamic>(ApiConstants.buildApiPath(path));
}

String _integrationSkipReason() =>
    _optionalIntegrationSkipReason() ?? 'Integration tests unavailable';

String? _optionalIntegrationSkipReason() =>
    TestEnvironment.skipIntegration() ?? TestEnvironment.skipNoApiKey();

bool _isSecureLoginHtml(dynamic payload) {
  return payload is String &&
      payload.contains('Access Temporarily Unavailable') &&
      payload.contains('1pctl user-info');
}

void main() {
  late DioClient client;
  late SettingV2Api api;
  bool canRun = false;

  setUpAll(() async {
    await TestEnvironment.initialize();
    canRun = TestEnvironment.canRunIntegrationTests;

    if (canRun) {
      client = DioClient(
        baseUrl: TestEnvironment.baseUrl,
        apiKey: TestEnvironment.apiKey,
      );
      api = SettingV2Api(client);
    }
  });

  group('Setting API客户端测试', () {
    test('配置验证 - API密钥与集成测试开关', () {
      appLogger.iWithPackage(_pkg, '========================================');
      appLogger.iWithPackage(_pkg, 'Setting API测试配置');
      appLogger.iWithPackage(_pkg, '========================================');
      appLogger.iWithPackage(_pkg, '服务器地址: ${TestEnvironment.baseUrl}');
      appLogger.iWithPackage(
          _pkg, '集成测试: ${TestEnvironment.runIntegrationTests}');
      appLogger.iWithPackage(
          _pkg, '真实API测试: ${TestEnvironment.runLiveApiTests}');
      appLogger.iWithPackage(_pkg,
          'API密钥: ${TestEnvironment.skipNoApiKey() == null ? "已配置" : "未配置"}');
      appLogger.iWithPackage(_pkg, '========================================');

      expect(canRun, equals(TestEnvironment.canRunIntegrationTests));
    });

    group('真实返回体结构校验', () {
      test('getDashboardMemo 应匹配真实字符串返回体', () async {
        if (!canRun) {
          appLogger.wWithPackage(_pkg, '跳过测试: ${_integrationSkipReason()}');
          return;
        }

        final raw = await _rawGet(client, '/core/settings/memo');
        _logSection('Raw /core/settings/memo',
            method: 'GET', path: '/core/settings/memo', response: raw.data);

        expect(raw.statusCode, equals(200));
        final response = await api.getDashboardMemo();
        expect(response.statusCode, equals(200));
        if (_isSecureLoginHtml(raw.data)) {
          expect(response.data, isNull);
        } else {
          expect(raw.data, isA<Map<String, dynamic>>());
          expect(raw.data, containsPair('code', 200));
          expect(raw.data, contains('data'));

          final rawMemo = (raw.data as Map<String, dynamic>)['data'];
          expect(rawMemo, anyOf(isNull, isA<String>()));
          expect(response.data, equals(rawMemo?.toString()));
        }
      });

      test('账号 Passkey 列表要求网页登录会话', () async {
        if (!canRun) {
          appLogger.wWithPackage(_pkg, '跳过测试: ${_integrationSkipReason()}');
          return;
        }

        await expectLater(
          client.dio.get<dynamic>(
            ApiConstants.buildApiPath('/core/auth/passkey/list'),
            options: DioClient.sensitiveOptions,
          ),
          throwsA(isA<DioException>().having(
            (error) => error.response?.data['code'],
            '1Panel response code',
            401,
          )),
        );
        final sessionClient = PanelSessionClient(
          baseUrl: TestEnvironment.baseUrl,
        );
        addTearDown(sessionClient.close);
        await expectLater(
          sessionClient.listPasskeys(),
          throwsA(
            isA<PanelSessionException>().having(
              (error) => error.code,
              '1Panel response code',
              401,
            ),
          ),
        );
      });

      test('getBaseDir 应匹配真实路径字符串返回体', () async {
        if (!canRun) {
          appLogger.wWithPackage(_pkg, '跳过测试: ${_integrationSkipReason()}');
          return;
        }

        final raw = await _rawGet(client, '/settings/basedir');
        _logSection('Raw /settings/basedir',
            method: 'GET', path: '/settings/basedir', response: raw.data);

        expect(raw.statusCode, equals(200));
        final response = await api.getBaseDir();
        expect(response.statusCode, equals(200));
        if (_isSecureLoginHtml(raw.data)) {
          expect(response.data, isNull);
        } else {
          expect(raw.data, isA<Map<String, dynamic>>());
          expect(raw.data, containsPair('code', 200));
          expect(raw.data, contains('data'));

          final rawBaseDir = (raw.data as Map<String, dynamic>)['data'];
          expect(rawBaseDir, isA<String>());
          expect((rawBaseDir as String).isNotEmpty, isTrue);
          expect(RegExp(r'^(/|[A-Za-z]:[\\/])').hasMatch(rawBaseDir), isTrue);
          expect(response.data, equals(rawBaseDir));
        }
      });

    });

    group('getSystemSettings - 获取系统设置', () {
      test('应该成功获取系统设置', () async {
        if (!canRun) {
          appLogger.wWithPackage(_pkg, '跳过测试: ${_integrationSkipReason()}');
          return;
        }

        final response = await api.getSystemSettings();

        expect(response.statusCode, equals(200));
        expect(response.data, isNotNull);
        expect(response.data, isA<SystemSettingInfo>());
      });
    });

    group('getTerminalSettings - 获取终端设置', () {
      test('应该成功获取终端设置', () async {
        if (!canRun) {
          appLogger.wWithPackage(_pkg, '跳过测试: ${_integrationSkipReason()}');
          return;
        }

        final response = await api.getTerminalSettings();

        expect(response.statusCode, equals(200));
        expect(response.data, isNotNull);
        expect(response.data, isA<TerminalInfo>());
      });
    });

    group('getNetworkInterfaces - 获取网络接口列表', () {
      test('应该成功获取网络接口列表', () async {
        if (!canRun) {
          appLogger.wWithPackage(_pkg, '跳过测试: ${_integrationSkipReason()}');
          return;
        }

        final response = await api.getNetworkInterfaces();

        expect(response.statusCode, equals(200));
      });
    });

    group('generateApiKey - 生成API密钥', () {
      test('通过 API 通道轮换面板 API Key 属于禁止修改面，默认跳过真实调用',
          () async {
        // 安全红线：generateApiKey 会真实轮换面板 API Key，一旦被服务器接受，
        // .env 中的 PANEL_API_KEY 将立即失效并导致所有后续集成测试失败。
        // 因此本测试在任何模式下都只做说明性验证，绝不发送真实修改请求。
        final skipReason = _optionalIntegrationSkipReason() ??
            TestEnvironment.skipDestructive();
        if (skipReason != null) {
          appLogger.wWithPackage(_pkg, '跳过测试: $skipReason');
          return;
        }
        appLogger.wWithPackage(
          _pkg,
          'generateApiKey 属于禁止修改面（面板 API Key 轮换），'
          '自动化集成测试不允许真实调用，仅保留只读验证路径',
        );
      });
    });
  });

  group('Setting API性能测试', () {
    test('getSystemSettings响应时间应该小于3秒', () async {
      if (!canRun) {
        appLogger.wWithPackage(_pkg, '跳过测试: ${_integrationSkipReason()}');
        return;
      }

      final timer = TestPerformanceTimer('getSystemSettings');
      timer.start();
      await api.getSystemSettings();
      timer.stop();
      timer.logResult();
      expect(timer.duration.inMilliseconds, lessThan(3000));
    });

    test('getTerminalSettings响应时间应该小于3秒', () async {
      if (!canRun) {
        appLogger.wWithPackage(_pkg, '跳过测试: ${_integrationSkipReason()}');
        return;
      }

      final timer = TestPerformanceTimer('getTerminalSettings');
      timer.start();
      await api.getTerminalSettings();
      timer.stop();
      timer.logResult();
      expect(timer.duration.inMilliseconds, lessThan(3000));
    });
  });
}
