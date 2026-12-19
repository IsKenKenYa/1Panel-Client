import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:encrypt/encrypt.dart' as crypto_enc;
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/core/config/api_config.dart';
import 'package:onepanel_client/core/services/passkey_service.dart';
import 'package:onepanel_client/features/security/panel_account_security_provider.dart';
import 'package:pointycastle/asymmetric/api.dart' show RSAPrivateKey;

const String _privateKeyPem = '''-----BEGIN RSA PRIVATE KEY-----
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

const String _publicKeyPem = '''-----BEGIN PUBLIC KEY-----
MIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8AMIIBCgKCAQEAt0gKugCOjfwavFN/Xfht
vB2yYD1cgLbU+y3SvFVFIRhNVs/eEzuMwV+nRQE7wVX1lD7XKuECqnvGja4Ewmoq
Evhp8djNAhv9qRd5etEIh/DSc/ZK/znWTRDoDPLqOusHjZ8Av/HReKgu6ClKftZm
EC6FwBjtleGFq0Dzk9qzEpw5Lb6blO6g1eh98cndwx7cnFpTaA8FdHx7PgKzK4wT
pkDFkUG6WJAn0zkycg0hthYxWl/8O7StlaG0y/u3VNJ8F8qdg0ek6gZven1gDWT3
SQsA3NcmayqrCbYNq3tckpBiADsEIn1supLGRSplKlcEmKgIJiQnU5fBOnIQuvOv
PwIDAQAB
-----END PUBLIC KEY-----''';

class _TestPlatformPasskeyService extends PasskeyService {
  _TestPlatformPasskeyService();

  PasskeyAvailabilityResult availability =
      const PasskeyAvailabilityResult.supported();
  Map<String, dynamic>? lastNormalizedRequest;

  @override
  bool hasRelyingPartyAssociation(String serverUrl) => true;

  @override
  Future<PasskeyAvailabilityResult> getAvailability() async => availability;

  @override
  Future<Map<String, dynamic>> registerCredential(
    Map<String, dynamic> publicKey,
  ) async {
    lastNormalizedRequest = publicKey;
    return <String, dynamic>{
      'id': 'new-passkey-id',
      'rawId': 'bmV3LXBhc3NrZXktaWQ',
      'type': 'public-key',
      'response': <String, dynamic>{
        'clientDataJSON': 'Y2xpZW50',
        'attestationObject': 'YXR0ZXN0',
      },
      'clientExtensionResults': <String, dynamic>{},
    };
  }
}

void main() {
  late HttpServer server;
  late Uri baseUri;

  setUp(() async {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    baseUri = Uri.parse('http://127.0.0.1:${server.port}');
  });

  tearDown(() async {
    await server.close(force: true);
  });

  String decryptPassword(String encrypted) {
    final parts = encrypted.split(':');
    final parsed = crypto_enc.RSAKeyParser().parse(_privateKeyPem);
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

  test('manages login, MFA bind/unbind, Passkey register/delete and signOut',
      () async {
    var mfaEnabled = false;
    var sessionValid = false;
    var failCurrentWith500 = false;
    final passkeys = <Map<String, dynamic>>[];

    server.listen((request) async {
      final path = request.uri.path;
      final bodyText = await utf8.decoder.bind(request).join();
      final body = bodyText.isEmpty
          ? const <String, dynamic>{}
          : Map<String, dynamic>.from(jsonDecode(bodyText) as Map);

      void respond(Object? data, {int code = 200, String msg = ''}) {
        request.response.statusCode = 200;
        request.response.headers.contentType = ContentType.json;
        if (path == '/api/v2/core/auth/setting') {
          final pubB64 = base64.encode(utf8.encode(_publicKeyPem));
          request.response.headers.add(
            HttpHeaders.setCookieHeader,
            'panel_public_key="$pubB64"; Path=/',
          );
        }
        request.response.write(
          jsonEncode(<String, dynamic>{'code': code, 'message': msg, 'data': data}),
        );
      }

      if (path == '/api/v2/core/auth/setting') {
        respond(<String, dynamic>{'needCaptcha': false, 'passkeySetting': true});
      } else if (path == '/api/v2/core/auth/login') {
        final plain = decryptPassword(body['password'] as String);
        if (plain == 'pass123') {
          sessionValid = true;
          request.response.headers.add(
            HttpHeaders.setCookieHeader,
            'psession=sess-1; Path=/',
          );
          request.response.headers.add(
            HttpHeaders.setCookieHeader,
            'pcsrftoken=csrf-1; Path=/',
          );
          respond(<String, dynamic>{'name': 'admin', 'mfaStatus': 'Disable'});
        } else {
          respond(null, code: 401, msg: 'ErrAuth');
        }
      } else if (path == '/api/v2/core/auth/current') {
        if (!sessionValid) {
          respond(null, code: 401, msg: 'ErrUnauthorized');
        } else if (failCurrentWith500) {
          respond(null, code: 500, msg: 'temporary error');
        } else {
          respond(<String, dynamic>{
            'name': 'admin',
            'mfaStatus': mfaEnabled ? 'Enable' : 'Disable',
            'mfaInterval': 30,
          });
        }
      } else if (path == '/api/v2/core/auth/mfa') {
        respond(<String, dynamic>{
          'secret': 'SECRETKEY1234567',
          'qrImage': 'data:image/png;base64,AQID',
        });
      } else if (path == '/api/v2/core/auth/mfa/bind') {
        mfaEnabled = true;
        respond(null);
      } else if (path == '/api/v2/core/auth/mfa/close') {
        mfaEnabled = false;
        respond(null);
      } else if (path == '/api/v2/core/auth/passkey/list') {
        respond(passkeys);
      } else if (path == '/api/v2/core/auth/passkey/register/begin') {
        respond(<String, dynamic>{
          'sessionId': 'pk-1',
          'publicKey': <String, dynamic>{
            'challenge': 'Y2hhbA',
            'rp': <String, dynamic>{'id': '127.0.0.1', 'name': ''},
            'user': <String, dynamic>{'id': 'dXNlcg', 'name': 'admin'},
            'authenticatorSelection': <String, dynamic>{
              'userVerification': 'required',
            },
          },
        });
      } else if (path == '/api/v2/core/auth/passkey/register/finish') {
        passkeys.add(<String, dynamic>{
          'id': body['id'],
          'name': 'Work Mac',
          'createdAt': '2026-11-28 12:00:00',
          'lastUsedAt': '',
        });
        respond(null);
      } else if (path == '/api/v2/core/auth/passkey/del') {
        passkeys.removeWhere((e) => e['id'] == body['id']);
        respond(null);
      } else if (path == '/api/v2/core/auth/logout') {
        sessionValid = false;
        respond(null);
      } else {
        request.response.statusCode = 404;
      }
      await request.response.close();
    });

    final passkeyService = _TestPlatformPasskeyService();
    final serverConfig = ApiConfig(
      id: 'srv-1',
      name: 'Test 1Panel',
      url: baseUri.toString(),
      apiKey: 'api-key',
      panelType: ApiConfig.onePanelType,
    );
    final provider = PanelAccountSecurityProvider(
      server: serverConfig,
      passkeyService: passkeyService,
    );
    addTearDown(provider.dispose);

    await provider.initialize();
    expect(provider.passkeyAvailability.isSupported, isTrue);
    expect(provider.isHttpsConnection, isFalse);
    expect(provider.canRegisterPasskey, isFalse);

    await provider.prepareLogin();
    expect(provider.needsCaptcha, isFalse);

    // Unconfirmed HTTP / insecure TLS login must be refused.
    expect(
      await provider.signInWithPassword(
        username: 'admin',
        password: 'pass123',
        language: 'zh',
      ),
      isFalse,
    );
    expect(provider.loginError, isNotNull);

    provider.confirmUntrustedTransport();
    final signedIn = await provider.signInWithPassword(
      username: 'admin',
      password: 'pass123',
      language: 'zh',
    );
    expect(signedIn, isTrue);
    expect(provider.sessionActive, isTrue);
    expect(provider.currentUser?.name, 'admin');
    expect(provider.mfaEnabled, isFalse);

    expect(await provider.loadMfaSetup(), isTrue);
    expect(provider.mfaSetup?.secret, 'SECRETKEY1234567');

    expect(await provider.bindMfa('123456'), isTrue);
    expect(provider.mfaEnabled, isTrue);
    expect(provider.mfaSetup, isNull);

    expect(await provider.unbindMfa(), isTrue);
    expect(provider.mfaEnabled, isFalse);

    expect(await provider.registerPasskey('Work Mac'), isTrue);
    expect(
      (passkeyService.lastNormalizedRequest?['authenticatorSelection']
          as Map)['requireResidentKey'],
      isFalse,
    );
    expect(provider.passkeys.map((e) => e.id), ['new-passkey-id']);

    expect(await provider.deletePasskey('new-passkey-id'), isTrue);
    expect(provider.passkeys, isEmpty);

    // Non-401 refresh error preserves active session and sets refreshError for L3 toast.
    failCurrentWith500 = true;
    await provider.refreshSessionData();
    expect(provider.sessionActive, isTrue);
    expect(provider.currentUser?.name, 'admin');
    expect(provider.refreshError, isNotNull);
    expect(provider.actionError, isNull);

    failCurrentWith500 = false;
    await provider.refreshSessionData();
    expect(provider.refreshError, isNull);

    // 401 expires session cleanly.
    sessionValid = false;
    await provider.refreshSessionData();
    expect(provider.sessionActive, isFalse);
    expect(provider.actionError, isNotNull);

    await provider.signOut();
    expect(provider.currentUser, isNull);
    expect(provider.actionError, isNull);
  });

  test('preserves panel language, preserves loginError after captcha refresh, and blocks browser runtime',
      () async {
    String? submittedLanguage;
    var captchaRequests = 0;

    server.listen((request) async {
      final path = request.uri.path;
      final bodyText = await utf8.decoder.bind(request).join();
      final body = bodyText.isEmpty
          ? const <String, dynamic>{}
          : Map<String, dynamic>.from(jsonDecode(bodyText) as Map);

      void respond(Object? data, {int code = 200, String msg = ''}) {
        request.response.statusCode = 200;
        request.response.headers.contentType = ContentType.json;
        if (path == '/api/v2/core/auth/setting') {
          final pubB64 = base64.encode(utf8.encode(_publicKeyPem));
          request.response.headers.add(
            HttpHeaders.setCookieHeader,
            'panel_public_key="$pubB64"; Path=/',
          );
        }
        request.response.write(
          jsonEncode(<String, dynamic>{'code': code, 'message': msg, 'data': data}),
        );
      }

      if (path == '/api/v2/core/auth/setting') {
        respond(<String, dynamic>{
          'needCaptcha': false,
          'passkeySetting': false,
          'language': 'en',
        });
      } else if (path == '/api/v2/core/auth/captcha') {
        captchaRequests++;
        respond(<String, dynamic>{
          'captchaID': 'cap-$captchaRequests',
          'imagePath': 'data:image/png;base64,AQID',
        });
      } else if (path == '/api/v2/core/auth/login') {
        submittedLanguage = body['language'] as String?;
        respond(null, code: 401, msg: 'ErrAuth');
      } else {
        request.response.statusCode = 404;
      }
      await request.response.close();
    });

    final serverConfig = ApiConfig(
      id: 'srv-lang',
      name: 'Lang Server',
      url: baseUri.toString(),
      apiKey: 'api-key',
      panelType: ApiConfig.onePanelType,
    );
    final provider = PanelAccountSecurityProvider(
      server: serverConfig,
      passkeyService: _TestPlatformPasskeyService(),
    );
    addTearDown(provider.dispose);

    await provider.prepareLogin();
    expect(provider.panelLanguage, 'en');
    provider.confirmUntrustedTransport();

    final ok = await provider.signInWithPassword(
      username: 'admin',
      password: 'wrong',
      language: 'zh',
    );
    expect(ok, isFalse);
    expect(submittedLanguage, 'en');
    expect(captchaRequests, 1);
    expect(provider.needsCaptcha, isTrue);
    expect(provider.captcha?.captchaId, 'cap-1');
    expect(provider.loginError, '面板用户名或密码错误');

    final browserProvider = PanelAccountSecurityProvider(
      server: serverConfig,
      passkeyService: _TestPlatformPasskeyService(),
      isBrowserRuntime: true,
    );
    addTearDown(browserProvider.dispose);
    expect(browserProvider.isSessionLoginSupported, isFalse);
    await browserProvider.prepareLogin();
    expect(browserProvider.loginError, isNotNull);
  });

  test('keeps MFA available when passkey list endpoint returns 404 on older panel',
      () async {
    server.listen((request) async {
      final path = request.uri.path;
      request.response.statusCode = 200;
      request.response.headers.contentType = ContentType.json;
      if (path == '/api/v2/core/auth/setting') {
        final pubB64 = base64.encode(utf8.encode(_publicKeyPem));
        request.response.headers.add(
          HttpHeaders.setCookieHeader,
          'panel_public_key="$pubB64"; Path=/',
        );
        request.response.write(jsonEncode({
          'code': 200,
          'message': '',
          'data': {'needCaptcha': false, 'passkeySetting': false},
        }));
      } else if (path == '/api/v2/core/auth/login') {
        request.response.headers.add(
          HttpHeaders.setCookieHeader,
          'psession=sess-legacy; Path=/',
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
        request.response.headers.contentType = ContentType.html;
        request.response.write('<!doctype html><html><body>SPA</body></html>');
      } else if (path == '/api/v2/core/auth/mfa') {
        request.response.write(jsonEncode({
          'code': 200,
          'message': '',
          'data': {
            'secret': 'LEGACYMFASECRET1',
            'qrImage': 'data:image/png;base64,AQID',
          },
        }));
      } else {
        request.response.statusCode = 404;
      }
      await request.response.close();
    });

    final legacyServer = ApiConfig(
      id: 'srv-legacy',
      name: 'Legacy 1Panel',
      url: baseUri.toString(),
      apiKey: 'api-key',
      panelType: ApiConfig.onePanelType,
    );
    final provider = PanelAccountSecurityProvider(
      server: legacyServer,
      passkeyService: _TestPlatformPasskeyService(),
    );
    addTearDown(provider.dispose);

    await provider.initialize();
    provider.confirmUntrustedTransport();
    final loggedIn = await provider.signInWithPassword(
      username: 'admin',
      password: 'pw',
      language: 'zh',
    );
    expect(loggedIn, isTrue);
    expect(provider.sessionActive, isTrue);
    expect(provider.passkeysSupported, isFalse);
    expect(provider.canRegisterPasskey, isFalse);
    expect(await provider.loadMfaSetup(), isTrue);
    expect(provider.mfaSetup?.secret, 'LEGACYMFASECRET1');
  });

  test('logs out newly created session when hydration fails after login',
      () async {
    var logoutCalled = false;
    server.listen((request) async {
      final path = request.uri.path;
      request.response.statusCode = 200;
      request.response.headers.contentType = ContentType.json;
      if (path == '/api/v2/core/auth/setting') {
        final pubB64 = base64.encode(utf8.encode(_publicKeyPem));
        request.response.headers.add(
          HttpHeaders.setCookieHeader,
          'panel_public_key="$pubB64"; Path=/',
        );
        request.response.write(jsonEncode({
          'code': 200,
          'message': '',
          'data': {'needCaptcha': false, 'passkeySetting': false},
        }));
      } else if (path == '/api/v2/core/auth/login') {
        request.response.headers.add(
          HttpHeaders.setCookieHeader,
          'psession=sess-orphan; Path=/',
        );
        request.response.write(jsonEncode({
          'code': 200,
          'message': '',
          'data': {'name': 'admin', 'mfaStatus': 'Disable'},
        }));
      } else if (path == '/api/v2/core/auth/current') {
        request.response.write(jsonEncode({
          'code': 500,
          'message': 'internal failure',
          'data': null,
        }));
      } else if (path == '/api/v2/core/auth/logout') {
        logoutCalled = true;
        request.response.write(jsonEncode({'code': 200, 'message': '', 'data': null}));
      } else {
        request.response.statusCode = 404;
      }
      await request.response.close();
    });

    final serverConfig = ApiConfig(
      id: 'srv-hydrate-fail',
      name: 'Hydrate Fail',
      url: baseUri.toString(),
      apiKey: 'api-key',
      panelType: ApiConfig.onePanelType,
    );
    final provider = PanelAccountSecurityProvider(
      server: serverConfig,
      passkeyService: _TestPlatformPasskeyService(),
    );
    addTearDown(provider.dispose);

    provider.confirmUntrustedTransport();
    final loggedIn = await provider.signInWithPassword(
      username: 'admin',
      password: 'pw',
      language: 'zh',
    );
    expect(loggedIn, isFalse);
    expect(provider.sessionActive, isFalse);
    expect(logoutCalled, isTrue);
  });

  test('ignores stale MFA setup result after signOut and reports logout failure',
      () async {
    final mfaArrived = Completer<void>();
    final mfaRelease = Completer<void>();

    server.listen((request) async {
      final path = request.uri.path;
      request.response.statusCode = 200;
      request.response.headers.contentType = ContentType.json;
      if (path == '/api/v2/core/auth/setting') {
        final pubB64 = base64.encode(utf8.encode(_publicKeyPem));
        request.response.headers.add(
          HttpHeaders.setCookieHeader,
          'panel_public_key="$pubB64"; Path=/',
        );
        request.response.write(jsonEncode({
          'code': 200,
          'message': '',
          'data': {'needCaptcha': false, 'passkeySetting': false},
        }));
      } else if (path == '/api/v2/core/auth/login') {
        request.response.headers.add(
          HttpHeaders.setCookieHeader,
          'psession=sess-epoch; Path=/',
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
      } else if (path == '/api/v2/core/auth/mfa') {
        if (!mfaArrived.isCompleted) mfaArrived.complete();
        await mfaRelease.future;
        request.response.write(jsonEncode({
          'code': 200,
          'message': '',
          'data': {
            'secret': 'STALESECRET99999',
            'qrImage': 'data:image/png;base64,AQID',
          },
        }));
      } else if (path == '/api/v2/core/auth/logout') {
        request.response.statusCode = 500;
        request.response.write(jsonEncode({'code': 500, 'message': 'down', 'data': null}));
      } else {
        request.response.statusCode = 404;
      }
      await request.response.close();
    });
    addTearDown(() {
      if (!mfaRelease.isCompleted) mfaRelease.complete();
    });

    final serverConfig = ApiConfig(
      id: 'srv-epoch',
      name: 'Epoch Check',
      url: baseUri.toString(),
      apiKey: 'api-key',
      panelType: ApiConfig.onePanelType,
    );
    final provider = PanelAccountSecurityProvider(
      server: serverConfig,
      passkeyService: _TestPlatformPasskeyService(),
    );
    addTearDown(provider.dispose);

    provider.confirmUntrustedTransport();
    expect(
      await provider.signInWithPassword(
        username: 'admin',
        password: 'pw',
        language: 'zh',
      ),
      isTrue,
    );

    final pendingMfa = provider.loadMfaSetup();
    await mfaArrived.future;

    final pendingSignOut = provider.signOut();
    mfaRelease.complete();
    expect(await pendingMfa, isFalse);
    expect(provider.mfaSetup, isNull);
    final remoteRevoked = await pendingSignOut;
    expect(remoteRevoked, isFalse);
    expect(provider.sessionActive, isFalse);
    expect(provider.actionError, contains('未能确认面板端注销'));
  });

  test('hydration aborted by signOut returns false and revokes server session',
      () async {
    final currentArrived = Completer<void>();
    final currentRelease = Completer<void>();
    var logoutCalled = false;

    server.listen((request) async {
      final path = request.uri.path;
      request.response.statusCode = 200;
      request.response.headers.contentType = ContentType.json;
      if (path == '/api/v2/core/auth/setting') {
        final pubB64 = base64.encode(utf8.encode(_publicKeyPem));
        request.response.headers.add(
          HttpHeaders.setCookieHeader,
          'panel_public_key="$pubB64"; Path=/',
        );
        request.response.write(jsonEncode({
          'code': 200,
          'message': '',
          'data': {'needCaptcha': false, 'passkeySetting': false},
        }));
      } else if (path == '/api/v2/core/auth/login') {
        request.response.headers.add(
          HttpHeaders.setCookieHeader,
          'psession=sess-abort; Path=/',
        );
        request.response.write(jsonEncode({
          'code': 200,
          'message': '',
          'data': {'name': 'admin', 'mfaStatus': 'Disable'},
        }));
      } else if (path == '/api/v2/core/auth/current') {
        if (!currentArrived.isCompleted) currentArrived.complete();
        await currentRelease.future;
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
      } else {
        request.response.statusCode = 404;
      }
      await request.response.close();
    });
    addTearDown(() {
      if (!currentRelease.isCompleted) currentRelease.complete();
    });

    final serverConfig = ApiConfig(
      id: 'srv-abort',
      name: 'Abort Check',
      url: baseUri.toString(),
      apiKey: 'api-key',
      panelType: ApiConfig.onePanelType,
    );
    final provider = PanelAccountSecurityProvider(
      server: serverConfig,
      passkeyService: _TestPlatformPasskeyService(),
    );
    addTearDown(provider.dispose);

    provider.confirmUntrustedTransport();
    final pendingLogin = provider.signInWithPassword(
      username: 'admin',
      password: 'pw',
      language: 'zh',
    );
    await currentArrived.future;
    final pendingSignOut = provider.signOut();
    currentRelease.complete();

    expect(await pendingLogin, isFalse);
    expect(await pendingSignOut, isTrue);
    expect(provider.sessionActive, isFalse);
    expect(logoutCalled, isTrue);
  });

  test('revokes session if provider is disposed while login is in flight',
      () async {
    final loginArrived = Completer<void>();
    final loginRelease = Completer<void>();
    final logoutDone = Completer<void>();

    server.listen((request) async {
      final path = request.uri.path;
      request.response.statusCode = 200;
      request.response.headers.contentType = ContentType.json;
      if (path == '/api/v2/core/auth/setting') {
        final pubB64 = base64.encode(utf8.encode(_publicKeyPem));
        request.response.headers.add(
          HttpHeaders.setCookieHeader,
          'panel_public_key="$pubB64"; Path=/',
        );
        request.response.write(jsonEncode({
          'code': 200,
          'message': '',
          'data': {'needCaptcha': false, 'passkeySetting': false},
        }));
      } else if (path == '/api/v2/core/auth/login') {
        if (!loginArrived.isCompleted) loginArrived.complete();
        await loginRelease.future;
        request.response.headers.add(
          HttpHeaders.setCookieHeader,
          'psession=sess-dispose; Path=/',
        );
        request.response.write(jsonEncode({
          'code': 200,
          'message': '',
          'data': {'name': 'admin', 'mfaStatus': 'Disable'},
        }));
      } else if (path == '/api/v2/core/auth/logout') {
        request.response.write(jsonEncode({'code': 200, 'message': '', 'data': null}));
        if (!logoutDone.isCompleted) logoutDone.complete();
      } else {
        request.response.statusCode = 404;
      }
      await request.response.close();
    });
    addTearDown(() {
      if (!loginRelease.isCompleted) loginRelease.complete();
    });

    final serverConfig = ApiConfig(
      id: 'srv-dispose',
      name: 'Dispose Check',
      url: baseUri.toString(),
      apiKey: 'api-key',
      panelType: ApiConfig.onePanelType,
    );
    final provider = PanelAccountSecurityProvider(
      server: serverConfig,
      passkeyService: _TestPlatformPasskeyService(),
    );
    provider.confirmUntrustedTransport();
    final pendingLogin = provider.signInWithPassword(
      username: 'admin',
      password: 'pw',
      language: 'zh',
    );
    await loginArrived.future;
    provider.dispose();
    loginRelease.complete();

    expect(await pendingLogin, isFalse);
    await logoutDone.future.timeout(const Duration(seconds: 2));
  });

  test('serializes signOut before starting next login so old cookie cannot revoke new session',
      () async {
    final firstLoginArrived = Completer<void>();
    final firstLoginRelease = Completer<void>();
    var loginCount = 0;
    final events = <String>[];

    server.listen((request) async {
      final path = request.uri.path;
      request.response.statusCode = 200;
      request.response.headers.contentType = ContentType.json;
      if (path == '/api/v2/core/auth/setting') {
        final pubB64 = base64.encode(utf8.encode(_publicKeyPem));
        request.response.headers.add(
          HttpHeaders.setCookieHeader,
          'panel_public_key="$pubB64"; Path=/',
        );
        request.response.write(jsonEncode({
          'code': 200,
          'message': '',
          'data': {'needCaptcha': false, 'passkeySetting': false},
        }));
      } else if (path == '/api/v2/core/auth/login') {
        loginCount++;
        final currentAttempt = loginCount;
        events.add('login#$currentAttempt-start');
        if (currentAttempt == 1) {
          if (!firstLoginArrived.isCompleted) firstLoginArrived.complete();
          await firstLoginRelease.future;
        }
        request.response.headers.add(
          HttpHeaders.setCookieHeader,
          'psession=sess-$currentAttempt; Path=/',
        );
        events.add('login#$currentAttempt-end');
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
        events.add('logout');
        request.response.write(jsonEncode({'code': 200, 'message': '', 'data': null}));
      } else {
        request.response.statusCode = 404;
      }
      await request.response.close();
    });
    addTearDown(() {
      if (!firstLoginRelease.isCompleted) firstLoginRelease.complete();
    });

    final serverConfig = ApiConfig(
      id: 'srv-serial',
      name: 'Serial Check',
      url: baseUri.toString(),
      apiKey: 'api-key',
      panelType: ApiConfig.onePanelType,
    );
    final provider = PanelAccountSecurityProvider(
      server: serverConfig,
      passkeyService: _TestPlatformPasskeyService(),
    );
    addTearDown(provider.dispose);

    provider.confirmUntrustedTransport();
    final login1 = provider.signInWithPassword(
      username: 'admin',
      password: 'pw',
      language: 'zh',
    );
    await firstLoginArrived.future;

    final signOutFuture = provider.signOut();
    provider.confirmUntrustedTransport();
    final login2 = provider.signInWithPassword(
      username: 'admin',
      password: 'pw',
      language: 'zh',
    );

    firstLoginRelease.complete();
    expect(await login1, isFalse);
    expect(await signOutFuture, isTrue);
    expect(await login2, isTrue);
    expect(provider.sessionActive, isTrue);
    expect(
      events,
      ['login#1-start', 'login#1-end', 'logout', 'login#2-start', 'login#2-end'],
    );
  });

  test('keeps MFA active on Passkey 500 error, passes MFA title/interval, and waits for pending ops on signOut',
      () async {
    var passkeyShouldFail = true;
    String? receivedMfaTitle;
    int? receivedMfaInterval;
    final opArrived = Completer<void>();
    final opRelease = Completer<void>();
    final opOrder = <String>[];

    server.listen((request) async {
      final path = request.uri.path;
      final bodyText = await utf8.decoder.bind(request).join();
      final body = bodyText.isEmpty
          ? const <String, dynamic>{}
          : Map<String, dynamic>.from(jsonDecode(bodyText) as Map);

      request.response.statusCode = 200;
      request.response.headers.contentType = ContentType.json;
      if (path == '/api/v2/core/auth/setting') {
        final pubB64 = base64.encode(utf8.encode(_publicKeyPem));
        request.response.headers.add(
          HttpHeaders.setCookieHeader,
          'panel_public_key="$pubB64"; Path=/',
        );
        request.response.write(jsonEncode({
          'code': 200,
          'message': '',
          'data': {'needCaptcha': false, 'passkeySetting': true},
        }));
      } else if (path == '/api/v2/core/auth/login') {
        request.response.headers.add(
          HttpHeaders.setCookieHeader,
          'psession=sess-passkey500; Path=/',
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
        if (passkeyShouldFail) {
          request.response.write(jsonEncode({
            'code': 500,
            'message': 'temporary passkey timeout',
            'data': null,
          }));
        } else {
          request.response.write(jsonEncode({
            'code': 200,
            'message': '',
            'data': [
              {
                'id': 'pk-recovered',
                'name': 'Recovered Key',
                'createdAt': '2026-11-28',
                'lastUsedAt': '',
              },
            ],
          }));
        }
      } else if (path == '/api/v2/core/auth/mfa') {
        receivedMfaTitle = body['title'] as String?;
        receivedMfaInterval = body['interval'] as int?;
        opOrder.add('mfa-start');
        if (receivedMfaTitle == 'BlockOp') {
          if (!opArrived.isCompleted) opArrived.complete();
          await opRelease.future;
        }
        opOrder.add('mfa-end');
        request.response.write(jsonEncode({
          'code': 200,
          'message': '',
          'data': {
            'secret': 'CUSTOMTITLE12345',
            'qrImage': 'data:image/png;base64,AQID',
          },
        }));
      } else if (path == '/api/v2/core/auth/logout') {
        opOrder.add('logout');
        request.response.write(jsonEncode({'code': 200, 'message': '', 'data': null}));
      } else {
        request.response.statusCode = 404;
      }
      await request.response.close();
    });
    addTearDown(() {
      if (!opRelease.isCompleted) opRelease.complete();
    });

    final serverConfig = ApiConfig(
      id: 'srv-pk500',
      name: 'Prod Node A',
      url: baseUri.toString(),
      apiKey: 'api-key',
      panelType: ApiConfig.onePanelType,
    );
    final provider = PanelAccountSecurityProvider(
      server: serverConfig,
      passkeyService: _TestPlatformPasskeyService(),
    );
    addTearDown(provider.dispose);

    provider.confirmUntrustedTransport();
    expect(
      await provider.signInWithPassword(
        username: 'admin',
        password: 'pw',
        language: 'zh',
      ),
      isTrue,
    );
    expect(provider.sessionActive, isTrue);
    expect(provider.passkeysSupported, isTrue);
    expect(provider.passkeyLoadError, isNotNull);

    expect(await provider.loadMfaSetup(title: 'Prod-HK', interval: 45), isTrue);
    expect(receivedMfaTitle, 'Prod-HK');
    expect(receivedMfaInterval, 45);
    expect(provider.mfaSetup?.interval, 45);

    passkeyShouldFail = false;
    await provider.retryPasskeys();
    expect(provider.passkeyLoadError, isNull);
    expect(provider.passkeys.map((e) => e.id), ['pk-recovered']);

    // Refresh failure on Passkey endpoint preserves cached passkeys and sets refreshError.
    passkeyShouldFail = true;
    await provider.refreshSessionData();
    expect(provider.passkeys.map((e) => e.id), ['pk-recovered']);
    expect(provider.passkeyLoadError, isNull);
    expect(provider.refreshError, isNotNull);

    // signOut waits for an in-flight MFA setup operation before issuing logout.
    opOrder.clear();
    final blockedMfa = provider.loadMfaSetup(title: 'BlockOp', interval: 30);
    await opArrived.future;
    final signOutFuture = provider.signOut();
    opRelease.complete();
    expect(await blockedMfa, isFalse);
    expect(await signOutFuture, isTrue);
    expect(opOrder, ['mfa-start', 'mfa-end', 'logout']);
  });

  test('reports bindMfa success even when follow-up user refresh fails',
      () async {
    var failSecondCurrentCall = false;
    var currentCalls = 0;

    server.listen((request) async {
      final path = request.uri.path;
      request.response.statusCode = 200;
      request.response.headers.contentType = ContentType.json;
      if (path == '/api/v2/core/auth/setting') {
        final pubB64 = base64.encode(utf8.encode(_publicKeyPem));
        request.response.headers.add(
          HttpHeaders.setCookieHeader,
          'panel_public_key="$pubB64"; Path=/',
        );
        request.response.write(jsonEncode({
          'code': 200,
          'message': '',
          'data': {'needCaptcha': false, 'passkeySetting': false},
        }));
      } else if (path == '/api/v2/core/auth/login') {
        request.response.headers.add(
          HttpHeaders.setCookieHeader,
          'psession=sess-bind-ok; Path=/',
        );
        request.response.write(jsonEncode({
          'code': 200,
          'message': '',
          'data': {'name': 'admin', 'mfaStatus': 'Disable'},
        }));
      } else if (path == '/api/v2/core/auth/current') {
        currentCalls++;
        if (failSecondCurrentCall && currentCalls >= 2) {
          request.response.write(jsonEncode({
            'code': 500,
            'message': 'transient refresh error',
            'data': null,
          }));
        } else {
          request.response.write(jsonEncode({
            'code': 200,
            'message': '',
            'data': {'name': 'admin', 'mfaStatus': 'Disable', 'mfaInterval': 45},
          }));
        }
      } else if (path == '/api/v2/core/auth/passkey/list') {
        request.response.write(jsonEncode({'code': 200, 'message': '', 'data': []}));
      } else if (path == '/api/v2/core/auth/mfa') {
        request.response.write(jsonEncode({
          'code': 200,
          'message': '',
          'data': {
            'secret': 'BINDSECRET123456',
            'qrImage': 'data:image/png;base64,AQID',
          },
        }));
      } else if (path == '/api/v2/core/auth/mfa/bind') {
        request.response.write(jsonEncode({'code': 200, 'message': '', 'data': null}));
      } else if (path == '/api/v2/core/auth/logout') {
        request.response.write(jsonEncode({'code': 200, 'message': '', 'data': null}));
      } else {
        request.response.statusCode = 404;
      }
      await request.response.close();
    });

    final serverConfig = ApiConfig(
      id: 'srv-bind-ok',
      name: 'Bind Success',
      url: baseUri.toString(),
      apiKey: 'api-key',
      panelType: ApiConfig.onePanelType,
    );
    final provider = PanelAccountSecurityProvider(
      server: serverConfig,
      passkeyService: _TestPlatformPasskeyService(),
    );
    addTearDown(provider.dispose);

    provider.confirmUntrustedTransport();
    expect(
      await provider.signInWithPassword(
        username: 'admin',
        password: 'pw',
        language: 'zh',
      ),
      isTrue,
    );
    expect(provider.defaultMfaInterval, 45);
    expect(await provider.loadMfaSetup(interval: 45), isTrue);

    failSecondCurrentCall = true;
    expect(await provider.bindMfa('123456'), isTrue);
    expect(provider.mfaEnabled, isTrue);
    expect(provider.actionError, isNull);
    expect(provider.refreshError, isNotNull);
  });

  test('clearMfaSetup invalidates in-flight loadMfaSetup response', () async {
    final mfaArrived = Completer<void>();
    final mfaRelease = Completer<void>();

    server.listen((request) async {
      final path = request.uri.path;
      request.response.statusCode = 200;
      request.response.headers.contentType = ContentType.json;
      if (path == '/api/v2/core/auth/setting') {
        final pubB64 = base64.encode(utf8.encode(_publicKeyPem));
        request.response.headers.add(
          HttpHeaders.setCookieHeader,
          'panel_public_key="$pubB64"; Path=/',
        );
        request.response.write(jsonEncode({
          'code': 200,
          'message': '',
          'data': {'needCaptcha': false, 'passkeySetting': false},
        }));
      } else if (path == '/api/v2/core/auth/login') {
        request.response.headers.add(
          HttpHeaders.setCookieHeader,
          'psession=sess-mfa-epoch; Path=/',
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
      } else if (path == '/api/v2/core/auth/mfa') {
        if (!mfaArrived.isCompleted) mfaArrived.complete();
        await mfaRelease.future;
        request.response.write(jsonEncode({
          'code': 200,
          'message': '',
          'data': {
            'secret': 'STALEINTERVALSECRET',
            'qrImage': 'data:image/png;base64,AQID',
          },
        }));
      } else if (path == '/api/v2/core/auth/logout') {
        request.response.write(jsonEncode({'code': 200, 'message': '', 'data': null}));
      } else {
        request.response.statusCode = 404;
      }
      await request.response.close();
    });
    addTearDown(() {
      if (!mfaRelease.isCompleted) mfaRelease.complete();
    });

    final serverConfig = ApiConfig(
      id: 'srv-mfa-epoch',
      name: 'MFA Epoch',
      url: baseUri.toString(),
      apiKey: 'api-key',
      panelType: ApiConfig.onePanelType,
    );
    final provider = PanelAccountSecurityProvider(
      server: serverConfig,
      passkeyService: _TestPlatformPasskeyService(),
    );
    addTearDown(provider.dispose);

    provider.confirmUntrustedTransport();
    expect(
      await provider.signInWithPassword(
        username: 'admin',
        password: 'pw',
        language: 'zh',
      ),
      isTrue,
    );

    final pending = provider.loadMfaSetup(title: 'Node', interval: 30);
    await mfaArrived.future;
    provider.clearMfaSetup();
    mfaRelease.complete();

    expect(await pending, isFalse);
    expect(provider.mfaSetup, isNull);
  });

  test('invalid baseUrl enters init error state without throwing', () async {
    final invalidServer = ApiConfig(
      id: 'srv-invalid',
      name: 'Invalid',
      url: 'a',
      apiKey: 'api-key',
      panelType: ApiConfig.onePanelType,
    );
    final provider = PanelAccountSecurityProvider(
      server: invalidServer,
      passkeyService: _TestPlatformPasskeyService(),
    );
    addTearDown(provider.dispose);

    expect(provider.hasInitError, isTrue);
    expect(provider.initErrorKey, 'ErrSessionInvalidUrl');
    expect(provider.isSessionLoginSupported, isFalse);

    await provider.initialize();
    expect(provider.hasInitError, isTrue);
    await provider.retryInitialize();
    expect(provider.hasInitError, isTrue);
  });

  test('throwing clientFactory is caught and can recover on retryInitialize',
      () async {
    var attempts = 0;
    final server = ApiConfig(
      id: 'srv-retry',
      name: 'Retry',
      url: 'https://panel.example.test',
      apiKey: 'api-key',
      panelType: ApiConfig.onePanelType,
    );
    final provider = PanelAccountSecurityProvider(
      server: server,
      isBrowserRuntime: false,
      passkeyService: _TestPlatformPasskeyService(),
      clientFactory: (_) {
        attempts++;
        if (attempts == 1) {
          throw ArgumentError('bad url on first attempt');
        }
        throw StateError('unexpected');
      },
    );
    addTearDown(provider.dispose);

    expect(attempts, 1);
    expect(provider.hasInitError, isTrue);
    expect(provider.initErrorKey, 'ErrSessionInvalidUrl');

    await provider.retryInitialize();
    expect(attempts, 2);
    expect(provider.hasInitError, isTrue);
    expect(provider.initErrorKey, isNull);
  });
}
