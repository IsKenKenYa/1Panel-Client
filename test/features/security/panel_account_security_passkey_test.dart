import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/core/config/api_config.dart';
import 'package:onepanel_client/core/network/panel_session_client.dart';
import 'package:onepanel_client/core/services/passkey_service.dart';
import 'package:onepanel_client/features/security/panel_account_security_provider.dart';

class _StubPasskeyService extends PasskeyService {
  @override
  bool hasRelyingPartyAssociation(String serverUrl) => true;

  @override
  Future<PasskeyAvailabilityResult> getAvailability() async =>
      const PasskeyAvailabilityResult.supported();

  @override
  Future<Map<String, dynamic>> authenticateCredential(
    Map<String, dynamic> publicKey,
  ) async =>
      <String, dynamic>{
        'id': 'cred-login',
        'rawId': 'Y3JlZC1sb2dpbg',
        'type': 'public-key',
        'response': <String, dynamic>{
          'clientDataJSON': 'Y2xpZW50',
          'authenticatorData': 'YXV0aA',
          'signature': 'c2ln',
        },
        'clientExtensionResults': <String, dynamic>{},
      };
}

void main() {
  test('通行密钥登录成功后建立会话并刷新通行密钥列表', () async {
    late HttpServer server;
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() async => server.close(force: true));

    String? capturedSessionHeader;
    server.listen((request) async {
      final path = request.uri.path;
      void writeJson(Object? data, {List<String> setCookies = const []}) {
        request.response.statusCode = 200;
        request.response.headers.contentType = ContentType.json;
        for (final cookie in setCookies) {
          request.response.headers.add(HttpHeaders.setCookieHeader, cookie);
        }
        request.response.write(jsonEncode(<String, dynamic>{
          'code': 200,
          'message': '',
          'data': data,
        }));
      }

      if (path == '/api/v2/core/auth/setting') {
        writeJson(<String, dynamic>{
          'needCaptcha': false,
          'passkeySetting': true,
        });
      } else if (path == '/api/v2/core/auth/passkey/begin') {
        writeJson(<String, dynamic>{
          'sessionId': 'pk-login-sess',
          'publicKey': <String, dynamic>{
            'challenge': 'challenge-value',
            'rpId': '127.0.0.1',
            'allowCredentials': <dynamic>[],
          },
        });
      } else if (path == '/api/v2/core/auth/passkey/finish') {
        capturedSessionHeader = request.headers.value('Passkey-Session');
        writeJson(
          <String, dynamic>{'name': 'admin', 'role': 'ADMIN'},
          setCookies: [
            'psession=sess-token; Path=/; HttpOnly',
            'pcsrftoken=csrf-token; Path=/',
          ],
        );
      } else if (path == '/api/v2/core/auth/current') {
        writeJson(<String, dynamic>{
          'name': 'admin',
          'mfaStatus': 'Disable',
          'mfaInterval': 30,
        });
      } else if (path == '/api/v2/core/auth/passkey/list') {
        writeJson(<Map<String, dynamic>>[
          <String, dynamic>{
            'id': 'cred-login',
            'name': '登录设备',
            'createdAt': '2026-12-04 10:00:00',
            'lastUsedAt': '2026-12-04 10:05:00',
          },
        ]);
      } else {
        request.response.statusCode = 404;
      }
      await request.response.close();
    });

    final serverConfig = ApiConfig(
      id: 'srv-passkey',
      name: '1Panel Passkey',
      url: 'http://127.0.0.1:${server.port}',
      apiKey: 'open-key',
      panelType: ApiConfig.onePanelType,
    );
    final provider = PanelAccountSecurityProvider(
      server: serverConfig,
      passkeyService: _StubPasskeyService(),
    );
    addTearDown(provider.dispose);

    await provider.initialize();
    provider.confirmUntrustedTransport();
    await provider.prepareLogin();
    expect(provider.passkeySetting, isTrue);
    expect(provider.passkeyLoginAvailable, isTrue);

    final signedIn = await provider.signInWithPasskey();
    expect(signedIn, isTrue);
    expect(capturedSessionHeader, 'pk-login-sess');
    expect(provider.sessionActive, isTrue);
    expect(provider.passkeys.map((item) => item.id), <String>['cred-login']);
  });
}
