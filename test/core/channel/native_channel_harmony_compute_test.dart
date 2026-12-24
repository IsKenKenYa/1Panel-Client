import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/core/channel/native_channel_harmony_compute.dart';
import 'package:onepanel_client/core/config/api_config.dart';
import 'package:onepanel_client/core/network/api_client_manager.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    HttpOverrides.global = null;
  });

  late HttpServer server;
  late String serverUrl;
  final recordedPaths = <String>[];
  final recordedBodies = <String, Map<String, dynamic>>{};
  final secureStore = <String, String>{};
  const secureChannel = MethodChannel(
    'plugins.it_nomads.com/flutter_secure_storage',
  );

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    secureStore.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(secureChannel, (MethodCall call) async {
      final args = call.arguments as Map<dynamic, dynamic>?;
      final key = args?['key'] as String?;
      switch (call.method) {
        case 'read':
          return key == null ? null : secureStore[key];
        case 'write':
          if (key != null && args?['value'] != null) {
            secureStore[key] = args!['value'] as String;
          }
          return null;
        case 'delete':
          if (key != null) secureStore.remove(key);
          return null;
        case 'deleteAll':
          secureStore.clear();
          return null;
        case 'readAll':
          return Map<String, String>.from(secureStore);
        case 'containsKey':
          return key != null && secureStore.containsKey(key);
        default:
          return null;
      }
    });
    recordedPaths.clear();
    recordedBodies.clear();
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    serverUrl = 'http://${server.address.host}:${server.port}';
    server.listen((HttpRequest request) async {
      final path = request.uri.path;
      recordedPaths.add(path);
      final bodyText = await utf8.decoder.bind(request).join();
      if (bodyText.isNotEmpty) {
        recordedBodies[path] =
            Map<String, dynamic>.from(jsonDecode(bodyText) as Map);
      }
      request.response.headers.contentType = ContentType.json;
      Object? data;
      if (path.endsWith('/hermes/chat/sessions')) {
        data = <Map<String, dynamic>>[
          <String, dynamic>{
            'id': 's-1',
            'title': 'Session 1',
            'model': 'gpt-test',
            'messageCount': 3,
            'startedAt': '2026-12-19T00:00:00Z',
            'lastActive': '2026-12-19T01:00:00Z',
          },
        ];
      } else if (path.endsWith('/channel/feishu/get')) {
        data = <String, dynamic>{
          'enabled': true,
          'bots': <Map<String, dynamic>>[
            <String, dynamic>{'accountId': 'bot-feishu'},
          ],
        };
      } else if (path.endsWith('/channel/telegram/get') ||
          path.endsWith('/channel/discord/get') ||
          path.endsWith('/channel/dingtalk/get') ||
          path.endsWith('/channel/qqbot/get')) {
        data = <String, dynamic>{
          'enabled': false,
          'dmPolicy': 'pairing',
          'bots': const <dynamic>[],
        };
      } else if (path.endsWith('/channel/wecom/get')) {
        data = <String, dynamic>{
          'enabled': true,
          'dmPolicy': 'open',
          'botId': 'wecom-1',
        };
      } else if (path.endsWith('/channel/weixin/get')) {
        data = <String, dynamic>{'enabled': false};
      }
      request.response.write(jsonEncode(<String, dynamic>{
        'code': 200,
        'message': '',
        'data': data,
      }));
      await request.response.close();
    });
    await ApiConfigManager.saveConfig(
      ApiConfig(
        id: 'harmony-compute-test',
        name: 'Test Panel',
        url: serverUrl,
        apiKey: 'TEST_TOKEN',
      ),
    );
    await ApiConfigManager.setCurrentConfig('harmony-compute-test');
  });

  tearDown(() async {
    ApiClientManager.instance.removeClient('harmony-compute-test');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(secureChannel, null);
    await server.close(force: true);
  });

  test('dispatches getNativeAgentChannels and approveNativeAgentChannelPairing', () async {
    final channels = await NativeChannelHarmonyCompute.dispatch(
      'getNativeAgentChannels',
      <String, dynamic>{'agentId': 7},
    ) as List<dynamic>;
    expect(channels.length, 7);
    final feishu = channels.first as Map<String, dynamic>;
    expect(feishu['type'], 'feishu');
    expect(feishu['enabled'], isTrue);
    expect(feishu['accountId'], 'bot-feishu');

    final approve = await NativeChannelHarmonyCompute.dispatch(
      'approveNativeAgentChannelPairing',
      <String, dynamic>{
        'agentId': 7,
        'channelType': 'telegram',
        'code': '123456',
      },
    ) as Map<String, dynamic>;
    expect(approve['success'], isTrue);
    expect(
      recordedBodies['/api/v2/ai/agents/channel/pairing/approve'],
      <String, dynamic>{
        'agentId': 7,
        'type': 'telegram',
        'pairingCode': '123456',
      },
    );
  });

  test('dispatches Hermes session list, rename, and delete', () async {
    final sessions = await NativeChannelHarmonyCompute.dispatch(
      'getNativeHermesSessions',
      <String, dynamic>{'agentId': 7},
    ) as List<dynamic>;
    expect(sessions.length, 1);
    expect((sessions.first as Map<String, dynamic>)['id'], 's-1');

    final renamed = await NativeChannelHarmonyCompute.dispatch(
      'renameNativeHermesSession',
      <String, dynamic>{'agentId': 7, 'id': 's-1', 'title': 'Renamed'},
    ) as Map<String, dynamic>;
    expect(renamed['success'], isTrue);
    expect(
      recordedBodies['/api/v2/ai/agents/hermes/chat/sessions/rename'],
      <String, dynamic>{'agentId': 7, 'id': 's-1', 'title': 'Renamed'},
    );

    final deleted = await NativeChannelHarmonyCompute.dispatch(
      'deleteNativeHermesSession',
      <String, dynamic>{'agentId': 7, 'id': 's-1'},
    ) as Map<String, dynamic>;
    expect(deleted['success'], isTrue);
    expect(
      recordedBodies['/api/v2/ai/agents/hermes/chat/sessions/delete'],
      <String, dynamic>{'agentId': 7, 'id': 's-1'},
    );
  });

  test('omits weixin channel for openclaw agentType without calling weixin config endpoint', () async {
    final channels = await NativeChannelHarmonyCompute.dispatch(
      'getNativeAgentChannels',
      <String, dynamic>{'agentId': 7, 'agentType': 'openclaw'},
    ) as List<dynamic>;

    expect(channels.length, 6);
    expect(
      channels.any((item) => (item as Map<String, dynamic>)['type'] == 'weixin'),
      isFalse,
    );
    expect(
      recordedPaths.any((path) => path.endsWith('/channel/weixin/get')),
      isFalse,
    );
  });
}
