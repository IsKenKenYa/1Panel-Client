import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:encrypt/encrypt.dart' as crypto_enc;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/core/config/api_config.dart';
import 'package:onepanel_client/core/services/passkey_service.dart';
import 'package:onepanel_client/data/models/setting_models.dart';
import 'package:onepanel_client/features/security/panel_account_security_provider.dart';
import 'package:onepanel_client/features/security/security_verification_page.dart';
import 'package:onepanel_client/features/security/widgets/panel_session_auth_sheet.dart';
import 'package:onepanel_client/features/settings/providers/settings_provider.dart';
import 'package:onepanel_client/core/services/settings/settings_service.dart';
import 'package:onepanel_client/shared/shell/controllers/current_server_controller.dart';
import 'package:onepanel_client/l10n/generated/app_localizations.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:pointycastle/asymmetric/api.dart' show RSAPrivateKey;
import 'package:provider/provider.dart';

class _SandboxPathProvider extends PathProviderPlatform {
  _SandboxPathProvider(this.root);

  final String root;

  @override
  Future<String?> getApplicationSupportPath() async => '$root/support';

  @override
  Future<String?> getTemporaryPath() async => '$root/temp';
}

const String _testPrivPem = '''-----BEGIN RSA PRIVATE KEY-----
MIIEpAIBAAKCAQEAt0gKugCOjfwavFN/XfhtvB2yYD1cgLbU+y3SvFVFIRhNVs/e
EzuMwV+nRQE7wVX1lD7XKuECqnvGja4EwmoqEvhp8djNAhv9qRd5etEIh/DSc/ZK
/znWTRDoDPLqOusHjZ8Av/HReKgu6ClKftZmEC6FwBjtleGFq0Dzk9qzEpw5Lb6b
lO6g1eh98cndwx7cnFpTaA8FdHx7PgKzK4wTpkDFkUG6WJAn0zkycg0hthYxWl/8
O7StlaG0y/u3VNJ8F8qdg0ek6gZven1gDWT3SQsA3NcmayqrCbYNq3tckpBiADsE
In1supLGRSplKlcEmKgIJiQnU5fBOnIQuvOvPwIDAQABAoIBAALEhqGhht3XrdtD
SS4yyKuAoCDPOr+c6LQY72R+d1puhHtcFb104tKP5s4L0Z5blG4QzSQ+Rto8fEKt
PncWE5qk5518+z/2JVmjOlpBZu/9wpMgwCx8a4RPPFvEC3FQU0XW+G0rZNVsXZLm
aE+C2bvY9ctFGYMF524mMgvZrDpRWJYT/GCzVI5xF2oiKR6VFcc6uoj/fq+Kxz3K
A5AyMI6uGz/4Pdz3a/Hf9S23gXN6BzfBcxO392vUQTgiZUbBdyU17wXf0zHby9s6
oiVCGaxothvLiVMFW6qB3ftABQGtKLR9ZmTENmah0yj+cInMRhOlv4rxzMlFapNl
K2lu2YECgYEA4eeDmOJMF4Zgu5eCZNwguj4nGGfzoy5CgovCgrZtwcwyyzFG05LY
WTwdtuKtilsjj/QxLU8cu/pQc1HFK/j8fqgni3QJp82D+aY/opkoV8jj5+pI+pxJ
LEct3YEIrl0pUpwGxRPyjSgMGsvL2bHQ80TMBI1w4vTa4TgCHmDminECgYEAz7Le
gC7pGzWX3rRIjrluQLifmKiGJbCi5fXlNrNakNnLL7a9xbTCT46kDwSnM3dgU17f
1J29WCGFLwB3prZlCV/WWlMLsIkzTsxRixpL9MSBEm4LZt+9w0ybeKmyzSr1jemQ
hEkPfsB1XZIAofVxA3f6BA88oZdKdHnQsmIZzK8CgYAebStJXTl4da3ztk1mvkte
Kl7jp6SmFuX4ZVCWgHG6B4HT4lgyyPWA11r9Nfy/xNS+X9p7yssI+ob5cUsISCnh
+U4SN1fRlRmwd1bc1JodcL5ZjzGzJ3enkhK4YdfEfGHDcaZrxusFXh57QXW8ZXnK
OjrsZgyNVQNiEEQgyVZj0QKBgQDBu2xDUH5qvOC+AJe1WU133T4wnPET8uDfcy+s
iDsv5ZbbGK+G3IZqwvhQcdyr6uvUmChcIA5fSFT8dIkm3fb8eYJtmgzLTA6pr3dY
Mt0qoKhsUm0cNhLBOpHCSTfYm/uTtYrxeVyUtFxFPUyNxWz2+VAhvTym1YHDh2Sd
H1hFTQKBgQDPqk59Ar2Tde1k4I7DNnebWOBbrKKctBsoZJjTirU4cMOly/an7Dy9
nutZp0OInDIumS7OfixkyQlgX/OtggUlSF5VGjY7HmOa/ubbetHQAz4+9v7tUBZf
M4xQrubSNTEjwGonVy3XHy7kW0742l5n8pFboTt69qAiE5aihh4zJg==
-----END RSA PRIVATE KEY-----''';

const String _testPubPem = '''-----BEGIN PUBLIC KEY-----
MIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8AMIIBCgKCAQEAt0gKugCOjfwavFN/Xfht
vB2yYD1cgLbU+y3SvFVFIRhNVs/eEzuMwV+nRQE7wVX1lD7XKuECqnvGja4Ewmoq
Evhp8djNAhv9qRd5etEIh/DSc/ZK/znWTRDoDPLqOusHjZ8Av/HReKgu6ClKftZm
EC6FwBjtleGFq0Dzk9qzEpw5Lb6blO6g1eh98cndwx7cnFpTaA8FdHx7PgKzK4wT
pkDFkUG6WJAn0zkycg0hthYxWl/8O7StlaG0y/u3VNJ8F8qdg0ek6gZven1gDWT3
SQsA3NcmayqrCbYNq3tckpBiADsEIn1supLGRSplKlcEmKgIJiQnU5fBOnIQuvOv
PwIDAQAB
-----END PUBLIC KEY-----''';

final List<int> _valid1x1Png = base64.decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+ip1sAAAAASUVORK5CYII=',
);

class _StubServerController extends CurrentServerController {
  _StubServerController(this._server);

  final ApiConfig _server;

  @override
  ApiConfig? get currentServer => _server;

  @override
  bool get hasLoaded => true;

  @override
  bool get hasServer => true;
}

class _StubSettingsService extends SettingsService {
  _StubSettingsService({this.shouldThrow = false});

  final bool shouldThrow;

  @override
  Future<SystemSettingInfo?> getSystemSettings() async {
    if (shouldThrow) {
      throw Exception('API Key expired');
    }
    return const SystemSettingInfo(securityEntrance: 'mygate');
  }
}

class _StubPasskeyService extends PasskeyService {
  @override
  bool hasRelyingPartyAssociation(String serverUrl) => true;

  @override
  Future<PasskeyAvailabilityResult> getAvailability() async =>
      const PasskeyAvailabilityResult.supported();

  @override
  Future<Map<String, dynamic>> registerCredential(
    Map<String, dynamic> publicKey,
  ) async =>
      <String, dynamic>{
        'id': 'pk-added',
        'rawId': 'cGstYWRkZWQ',
        'type': 'public-key',
        'response': <String, dynamic>{
          'clientDataJSON': 'Y2xpZW50',
          'attestationObject': 'YXR0ZXN0',
        },
        'clientExtensionResults': <String, dynamic>{},
      };
}

void main() {
  late Directory sandbox;
  late PathProviderPlatform originalPathProvider;

  setUp(() async {
    final scratchRoot = Directory('${Directory.current.path}/.scratch');
    if (!scratchRoot.existsSync()) {
      await scratchRoot.create(recursive: true);
    }
    sandbox = await scratchRoot.createTemp('security_page_');
    originalPathProvider = PathProviderPlatform.instance;
    PathProviderPlatform.instance = _SandboxPathProvider(sandbox.path);
  });

  tearDown(() async {
    PathProviderPlatform.instance = originalPathProvider;
    if (sandbox.existsSync()) {
      await sandbox.delete(recursive: true);
    }
  });

  String decrypt(String cipher) {
    final parts = cipher.split(':');
    final parsed = crypto_enc.RSAKeyParser().parse(_testPrivPem);
    final rsa = crypto_enc.Encrypter(
      crypto_enc.RSA(
        privateKey: parsed as RSAPrivateKey,
        encoding: crypto_enc.RSAEncoding.PKCS1,
      ),
    );
    final aesKey = rsa.decrypt64(parts[0]);
    final aes = crypto_enc.Encrypter(
      crypto_enc.AES(
        crypto_enc.Key.fromUtf8(aesKey),
        mode: crypto_enc.AESMode.cbc,
        padding: 'PKCS7',
      ),
    );
    return aes.decrypt64(parts[2], iv: crypto_enc.IV.fromBase64(parts[1]));
  }

  Widget wrapPage(
    ApiConfig server, {
    PanelAccountSecurityProvider? accountProvider,
    SettingsProvider? settingsProvider,
    bool tickerEnabled = true,
  }) {
    return TickerMode(
      enabled: tickerEnabled,
      child: MultiProvider(
        providers: [
          ChangeNotifierProvider<CurrentServerController>.value(
            value: _StubServerController(server),
          ),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('zh'),
          home: SecurityVerificationPage(
            accountSecurityProvider: accountProvider,
            settingsProvider: settingsProvider,
          ),
        ),
      ),
    );
  }

  /// 有界推进若干帧，直到目标文本出现。
  ///
  /// 登录与 MFA 请求走真实异步，期间界面上有一直在转的进度指示器。
  /// `pumpAndSettle` 要等所有动画停下，遇到进度指示器会一直等到超时，
  /// 机器负载高时尤其容易发生，所以等待异步结果时只推进固定帧数。
  Future<void> pumpUntilText(
    WidgetTester tester,
    String text, {
    int attempts = 150,
  }) async {
    for (var attempt = 0; attempt < attempts; attempt += 1) {
      await tester.pump(const Duration(milliseconds: 30));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      if (find.text(text).evaluate().isNotEmpty) {
        return;
      }
    }
  }

  testWidgets('hides in-app MFA/Passkey sections on non-1Panel servers',
      (tester) async {
    final dpanelServer = ApiConfig(
      id: 'dp-1',
      name: 'DPanel',
      url: 'http://127.0.0.1:18807',
      apiKey: 'dp-token',
      panelType: 'dpanel',
    );

    await tester.pumpWidget(wrapPage(dpanelServer));
    await tester.pumpAndSettle();

    expect(find.text('面板账号安全'), findsOneWidget);
    expect(find.text('面板账号会话'), findsNothing);
  });

  testWidgets(
      'supports 1Panel in-app session login, MFA bind/unbind, and Passkey deletion',
      (tester) async {
    final previousOverrides = HttpOverrides.current;
    HttpOverrides.global = null;
    addTearDown(() => HttpOverrides.global = previousOverrides);

    late HttpServer server;
    var mfaBound = false;
    final passkeys = <Map<String, dynamic>>[
      <String, dynamic>{
        'id': 'pk-1',
        'name': 'Pixel Phone',
        'createdAt': '2026-11-28 09:00:00',
        'lastUsedAt': '',
      },
    ];

    await tester.runAsync(() async {
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((request) async {
        final path = request.uri.path;
        final text = await utf8.decoder.bind(request).join();
        final body = text.isEmpty
            ? const <String, dynamic>{}
            : Map<String, dynamic>.from(jsonDecode(text) as Map);

        void writeOk(Object? data) {
          request.response.statusCode = 200;
          request.response.headers.contentType = ContentType.json;
          request.response.write(
            jsonEncode(<String, dynamic>{
              'code': 200,
              'message': '',
              'data': data,
            }),
          );
        }

        if (path == '/api/v2/core/auth/setting') {
          final b64 = base64.encode(utf8.encode(_testPubPem));
          request.response.headers.add(
            HttpHeaders.setCookieHeader,
            'panel_public_key="$b64"; Path=/',
          );
          writeOk(<String, dynamic>{'needCaptcha': false, 'passkeySetting': true});
        } else if (path == '/api/v2/core/auth/login') {
          expect(decrypt(body['password'] as String), '1panel-pw');
          request.response.headers.add(
            HttpHeaders.setCookieHeader,
            'psession=sess-ui; Path=/',
          );
          request.response.headers.add(
            HttpHeaders.setCookieHeader,
            'pcsrftoken=csrf-ui; Path=/',
          );
          writeOk(<String, dynamic>{'name': 'admin', 'mfaStatus': 'Disable'});
        } else if (path == '/api/v2/core/auth/current') {
          writeOk(<String, dynamic>{
            'name': 'admin',
            'mfaStatus': mfaBound ? 'Enable' : 'Disable',
            'mfaInterval': 45,
          });
        } else if (path == '/api/v2/core/auth/mfa') {
          writeOk(<String, dynamic>{
            'secret': 'UISECRETABCDEF12',
            'qrImage': 'data:image/png;base64,${base64.encode(_valid1x1Png)}',
          });
        } else if (path == '/api/v2/core/auth/mfa/bind') {
          mfaBound = true;
          writeOk(null);
        } else if (path == '/api/v2/core/auth/mfa/close') {
          mfaBound = false;
          writeOk(null);
        } else if (path == '/api/v2/core/auth/passkey/list') {
          writeOk(passkeys);
        } else if (path == '/api/v2/core/auth/passkey/del') {
          passkeys.removeWhere((item) => item['id'] == body['id']);
          writeOk(null);
        } else if (path == '/api/v2/core/auth/logout') {
          writeOk(null);
        } else {
          request.response.statusCode = 404;
        }
        await request.response.close();
      });
    });
    addTearDown(() async => server.close(force: true));

    final apiServer = ApiConfig(
      id: 'srv-1p',
      name: '1Panel Node',
      url: 'http://127.0.0.1:${server.port}',
      apiKey: 'open-key',
      panelType: ApiConfig.onePanelType,
    );
    final settingsProvider = SettingsProvider(service: _StubSettingsService());
    final accountProvider = PanelAccountSecurityProvider(
      server: apiServer,
      passkeyService: _StubPasskeyService(),
    );

    await tester.runAsync(() async {
      await settingsProvider.loadSystemSettings();
      await accountProvider.initialize();
    });

    await tester.pumpWidget(
      wrapPage(
        apiServer,
        accountProvider: accountProvider,
        settingsProvider: settingsProvider,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('面板账号会话'), findsOneWidget);
    expect(find.text('登录面板账号'), findsOneWidget);

    await tester.tap(find.text('登录面板账号'));
    await tester.pumpAndSettle();

    // Unverified HTTP connection shows explicit risk confirmation before login sheet.
    expect(find.text('非受信任加密连接提示'), findsOneWidget);
    await tester.tap(find.text('确认'));
    await pumpUntilText(tester, '1Panel 会话验证');

    expect(find.text('1Panel 会话验证'), findsOneWidget);
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'admin');
    await tester.enterText(fields.at(1), '1panel-pw');
    await tester.runAsync(() async {
      await tester.tap(find.text('登录面板账号').last);
      await Future<void>.delayed(const Duration(milliseconds: 80));
    });
    await pumpUntilText(tester, '当前会话账号：admin');

    expect(find.text('当前会话账号：admin'), findsOneWidget);
    expect(find.text('Pixel Phone'), findsOneWidget);
    // Account-configured interval (45s) seeds the MFA interval input after login.
    expect(find.widgetWithText(TextField, '45'), findsOneWidget);

    await tester.runAsync(() async {
      await tester.tap(find.text('加载 MFA 信息'));
      await Future<void>.delayed(const Duration(milliseconds: 80));
    });
    await pumpUntilText(tester, 'UISECRETABCDEF12');
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.textContaining('UISECRETABCDEF12'), findsOneWidget);

    // Editing MFA interval invalidates stale QR/secret so updated config cannot mismatch.
    await tester.enterText(find.widgetWithText(TextField, '45'), '60');
    await tester.pumpAndSettle();
    expect(accountProvider.mfaSetup, isNull);
    expect(find.textContaining('UISECRETABCDEF12'), findsNothing);

    await tester.tap(find.text('加载 MFA 信息'));
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 30));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      if (accountProvider.mfaSetup != null) break;
    }
    await pumpUntilText(tester, 'UISECRETABCDEF12');
    await tester.pump(const Duration(milliseconds: 100));
    for (var i = 0; i < 30 && accountProvider.isBusy; i++) {
      await tester.pump(const Duration(milliseconds: 40));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
    }
    expect(find.textContaining('UISECRETABCDEF12'), findsOneWidget);

    await tester.ensureVisible(find.text('绑定MFA'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '123456');
    await tester.runAsync(() async {
      await tester.tap(find.text('绑定MFA'));
      await Future<void>.delayed(const Duration(milliseconds: 80));
    });
    await pumpUntilText(tester, '解绑MFA');
    for (var i = 0; i < 30 && accountProvider.isBusy; i++) {
      await tester.pump(const Duration(milliseconds: 40));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
    }
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('解绑MFA'), findsOneWidget);

    await tester.ensureVisible(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();
    await tester.tap(find.text('确认'));
    for (var i = 0; i < 15; i++) {
      await tester.pump(const Duration(milliseconds: 40));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      if (!accountProvider.isBusy && accountProvider.passkeys.isEmpty) {
        break;
      }
    }
    await tester.pump(const Duration(milliseconds: 300));

    expect(accountProvider.actionError, isNull);
    expect(accountProvider.passkeys, isEmpty);
    expect(find.text('Pixel Phone'), findsNothing);

    await tester.runAsync(() async {
      await accountProvider.signOut();
      accountProvider.dispose();
    });
    // Drain dart:io keep-alive (30s idle timeout) / snackbar FakeAsync timers created during interactive taps.
    await tester.pump(const Duration(seconds: 35));
    await tester.pumpAndSettle();
    settingsProvider.dispose();
  });

  testWidgets('ends active session when cached module becomes inactive',
      (tester) async {
    final previousOverrides = HttpOverrides.current;
    HttpOverrides.global = null;
    addTearDown(() => HttpOverrides.global = previousOverrides);

    var logoutCalled = false;
    late HttpServer server;
    await tester.runAsync(() async {
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((request) async {
        final path = request.uri.path;
        request.response.statusCode = 200;
        request.response.headers.contentType = ContentType.json;
        if (path == '/api/v2/core/auth/setting') {
          final b64 = base64.encode(utf8.encode(_testPubPem));
          request.response.headers.add(
            HttpHeaders.setCookieHeader,
            'panel_public_key="$b64"; Path=/',
          );
          request.response.write(jsonEncode({
            'code': 200,
            'message': '',
            'data': {'needCaptcha': false, 'passkeySetting': false},
          }));
        } else if (path == '/api/v2/core/auth/login') {
          request.response.headers.add(
            HttpHeaders.setCookieHeader,
            'psession=sess-switch; Path=/',
          );
          request.response.write(jsonEncode({
            'code': 200,
            'message': '',
            'data': {'name': 'admin', 'mfaStatus': 'Disable'},
          }));
        } else if (path == '/api/v2/core/auth/current') {
          request.response.write(jsonEncode({
            'code': 200,
            'message': '',
            'data': {'name': 'admin', 'mfaStatus': 'Disable', 'mfaInterval': 30},
          }));
        } else if (path == '/api/v2/core/auth/passkey/list') {
          request.response.write(jsonEncode({'code': 200, 'message': '', 'data': []}));
        } else if (path == '/api/v2/core/auth/logout') {
          logoutCalled = true;
          request.response.write(jsonEncode({'code': 200, 'message': '', 'data': null}));
        }
        await request.response.close();
      });
    });
    addTearDown(() async => server.close(force: true));

    final apiServer = ApiConfig(
      id: 'srv-switch',
      name: '1Panel Switch',
      url: 'http://127.0.0.1:${server.port}',
      apiKey: 'open-key',
      panelType: ApiConfig.onePanelType,
    );
    final settingsProvider = SettingsProvider(service: _StubSettingsService());
    final accountProvider = PanelAccountSecurityProvider(
      server: apiServer,
      passkeyService: _StubPasskeyService(),
    );
    await tester.runAsync(() async {
      await settingsProvider.loadSystemSettings();
      await accountProvider.initialize();
      accountProvider.confirmUntrustedTransport();
      await accountProvider.signInWithPassword(
        username: 'admin',
        password: 'pw',
        language: 'zh',
      );
    });
    expect(accountProvider.sessionActive, isTrue);

    await tester.pumpWidget(
      wrapPage(
        apiServer,
        accountProvider: accountProvider,
        settingsProvider: settingsProvider,
        tickerEnabled: true,
      ),
    );
    await tester.pumpAndSettle();

    await tester.pumpWidget(
      wrapPage(
        apiServer,
        accountProvider: accountProvider,
        settingsProvider: settingsProvider,
        tickerEnabled: false,
      ),
    );
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 40));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      if (logoutCalled && !accountProvider.sessionActive && !accountProvider.isBusy) {
        break;
      }
    }
    await tester.pumpAndSettle();

    expect(accountProvider.sessionActive, isFalse);
    expect(logoutCalled, isTrue);

    accountProvider.dispose();
    await tester.pump(const Duration(seconds: 5));
    settingsProvider.dispose();
  });

  testWidgets('hides in-app login button in browser runtime', (tester) async {
    final apiServer = ApiConfig(
      id: 'srv-web',
      name: '1Panel Web',
      url: 'https://panel.example.com',
      apiKey: 'open-key',
      panelType: ApiConfig.onePanelType,
    );
    final settingsProvider = SettingsProvider(service: _StubSettingsService());
    final accountProvider = PanelAccountSecurityProvider(
      server: apiServer,
      passkeyService: _StubPasskeyService(),
      isBrowserRuntime: true,
    );
    await tester.runAsync(() async {
      await settingsProvider.loadSystemSettings();
      await accountProvider.initialize();
      accountProvider.confirmUntrustedTransport();
    });

    await tester.pumpWidget(
      wrapPage(
        apiServer,
        accountProvider: accountProvider,
        settingsProvider: settingsProvider,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('登录面板账号'), findsNothing);
    expect(find.textContaining('Web 端'), findsOneWidget);

    accountProvider.dispose();
    settingsProvider.dispose();
  });

  testWidgets('does not open login dialog if module turns inactive during prepareLogin',
      (tester) async {
    final previousOverrides = HttpOverrides.current;
    HttpOverrides.global = null;
    addTearDown(() => HttpOverrides.global = previousOverrides);

    var settingRequests = 0;
    final settingArrived = Completer<void>();
    final settingCompleter = Completer<void>();
    late HttpServer server;
    await tester.runAsync(() async {
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((request) async {
        if (request.uri.path == '/api/v2/core/auth/setting') {
          settingRequests++;
          if (!settingArrived.isCompleted) {
            settingArrived.complete();
          }
          await settingCompleter.future;
          request.response.statusCode = 200;
          request.response.headers.contentType = ContentType.json;
          request.response.write(jsonEncode({
            'code': 200,
            'message': '',
            'data': {'needCaptcha': false, 'passkeySetting': false},
          }));
        } else {
          request.response.statusCode = 404;
        }
        await request.response.close();
      });
    });
    addTearDown(() async {
      if (!settingCompleter.isCompleted) {
        settingCompleter.complete();
      }
      await server.close(force: true);
    });

    final apiServer = ApiConfig(
      id: 'srv-race',
      name: '1Panel Race',
      url: 'http://127.0.0.1:${server.port}',
      apiKey: 'open-key',
      panelType: ApiConfig.onePanelType,
    );
    final settingsProvider = SettingsProvider(service: _StubSettingsService());
    final accountProvider = PanelAccountSecurityProvider(
      server: apiServer,
      passkeyService: _StubPasskeyService(),
    );
    await tester.runAsync(() async {
      await settingsProvider.loadSystemSettings();
      await accountProvider.initialize();
      accountProvider.confirmUntrustedTransport();
    });

    await tester.pumpWidget(
      wrapPage(
        apiServer,
        accountProvider: accountProvider,
        settingsProvider: settingsProvider,
        tickerEnabled: true,
      ),
    );
    await tester.pumpAndSettle();

    // Repeated taps while prepareLogin is pending only trigger one request.
    await tester.runAsync(() async {
      await tester.tap(find.text('登录面板账号'));
    });
    await tester.pump();
    await tester.runAsync(() async {
      await tester.tap(find.text('登录面板账号'));
    });
    for (var i = 0; i < 25; i++) {
      await tester.pump(const Duration(milliseconds: 20));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      if (settingArrived.isCompleted) break;
    }
    expect(settingArrived.isCompleted, isTrue);
    expect(settingRequests, 1);

    // Module becomes inactive before prepareLogin completes.
    await tester.pumpWidget(
      wrapPage(
        apiServer,
        accountProvider: accountProvider,
        settingsProvider: settingsProvider,
        tickerEnabled: false,
      ),
    );
    await tester.pump();

    settingCompleter.complete();
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 40));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
    }
    await tester.pumpAndSettle();

    expect(find.text('1Panel 会话验证'), findsNothing);

    accountProvider.dispose();
    await tester.pump(const Duration(seconds: 5));
    settingsProvider.dispose();
  });

  testWidgets('keeps panel session login accessible when system settings fail',
      (tester) async {
    final apiServer = ApiConfig(
      id: 'srv-expired-key',
      name: '1Panel Expired Key',
      url: 'https://panel.example.com',
      apiKey: 'expired-key',
      panelType: ApiConfig.onePanelType,
    );
    final settingsProvider =
        SettingsProvider(service: _StubSettingsService(shouldThrow: true));
    final accountProvider = PanelAccountSecurityProvider(
      server: apiServer,
      passkeyService: _StubPasskeyService(),
    );
    await tester.runAsync(() async {
      await settingsProvider.loadSystemSettings();
      await accountProvider.initialize();
    });
    expect(settingsProvider.loadError, isNotNull);

    await tester.pumpWidget(
      wrapPage(
        apiServer,
        accountProvider: accountProvider,
        settingsProvider: settingsProvider,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('面板账号会话'), findsOneWidget);
    expect(find.text('登录面板账号'), findsOneWidget);
    expect(find.text('重试'), findsOneWidget);
    expect(find.text('面板账号安全'), findsNothing);

    accountProvider.dispose();
    settingsProvider.dispose();
  });

  test('localizes panel session error server keys in English and Chinese', () async {
    final en = await AppLocalizations.delegate.load(const Locale('en'));
    final zh = await AppLocalizations.delegate.load(const Locale('zh'));

    expect(
      localizePanelSessionError(en, serverKey: 'ErrAuth'),
      'Incorrect panel username or password',
    );
    expect(
      localizePanelSessionError(zh, serverKey: 'ErrAuth'),
      '面板用户名或密码错误',
    );
    expect(
      localizePanelSessionError(en, serverKey: 'ErrCaptchaCode'),
      'Incorrect verification code',
    );
    expect(
      localizePanelSessionError(en, serverKey: 'ErrMFA'),
      'Invalid or expired 2FA code',
    );
    expect(
      localizePanelSessionError(en, serverKey: 'ErrSessionInvalidUrl'),
      en.webConnectionAddressInvalid,
    );
    expect(
      localizePanelSessionError(zh, serverKey: 'ErrSessionInvalidUrl'),
      zh.webConnectionAddressInvalid,
    );
  });

  testWidgets('invalid server url renders readable error and retry button',
      (tester) async {
    final invalidServer = ApiConfig(
      id: 'srv-invalid-url',
      name: 'Invalid',
      url: 'a',
      apiKey: 'api-key',
      panelType: ApiConfig.onePanelType,
    );
    final settingsProvider = SettingsProvider(
      service: _StubSettingsService(),
    );
    await tester.pumpWidget(
      wrapPage(
        invalidServer,
        settingsProvider: settingsProvider,
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(
      find.text('请输入有效的 HTTP 或 HTTPS 地址，地址中不能包含用户名和密码'),
      findsOneWidget,
    );
    expect(find.text('重试'), findsOneWidget);

    await tester.tap(find.text('重试'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    settingsProvider.dispose();
  });

  testWidgets('invalid server url with failing settings renders only one error card',
      (tester) async {
    final invalidServer = ApiConfig(
      id: 'srv-invalid-both',
      name: 'Invalid',
      url: 'a',
      apiKey: 'api-key',
      panelType: ApiConfig.onePanelType,
    );
    final settingsProvider = SettingsProvider(
      service: _StubSettingsService(shouldThrow: true),
    );
    await tester.runAsync(() async {
      await settingsProvider.loadSystemSettings();
    });
    expect(settingsProvider.loadError, isNotNull);

    await tester.pumpWidget(
      wrapPage(
        invalidServer,
        settingsProvider: settingsProvider,
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('加载失败'), findsOneWidget);
    expect(find.text('重试'), findsOneWidget);
    expect(
      find.text('请输入有效的 HTTP 或 HTTPS 地址，地址中不能包含用户名和密码'),
      findsOneWidget,
    );

    settingsProvider.dispose();
  });
}
