import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:encrypt/encrypt.dart' as crypto_enc;
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/core/network/panel_password_encryptor.dart';
import 'package:onepanel_client/core/network/panel_session_client.dart';
import 'package:pointycastle/asymmetric/api.dart' show RSAPrivateKey;

const String _testPrivateKeyPem = '''-----BEGIN RSA PRIVATE KEY-----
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

const String _testPublicKeyPem = '''-----BEGIN PUBLIC KEY-----
MIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8AMIIBCgKCAQEAt0gKugCOjfwavFN/Xfht
vB2yYD1cgLbU+y3SvFVFIRhNVs/eEzuMwV+nRQE7wVX1lD7XKuECqnvGja4Ewmoq
Evhp8djNAhv9qRd5etEIh/DSc/ZK/znWTRDoDPLqOusHjZ8Av/HReKgu6ClKftZm
EC6FwBjtleGFq0Dzk9qzEpw5Lb6blO6g1eh98cndwx7cnFpTaA8FdHx7PgKzK4wT
pkDFkUG6WJAn0zkycg0hthYxWl/8O7StlaG0y/u3VNJ8F8qdg0ek6gZven1gDWT3
SQsA3NcmayqrCbYNq3tckpBiADsEIn1supLGRSplKlcEmKgIJiQnU5fBOnIQuvOv
PwIDAQAB
-----END PUBLIC KEY-----''';

String _decryptPanelPassword(String encryptedPayload, String privateKeyPem) {
  final parts = encryptedPayload.split(':');
  expect(parts, hasLength(3));
  final parsed = crypto_enc.RSAKeyParser().parse(privateKeyPem);
  final privateKey = parsed as RSAPrivateKey;
  final rsaDecrypter = crypto_enc.Encrypter(
    crypto_enc.RSA(
      privateKey: privateKey,
      encoding: crypto_enc.RSAEncoding.PKCS1,
    ),
  );
  final aesKeyHex = rsaDecrypter.decrypt64(parts[0]);
  expect(aesKeyHex.length, 32);

  final aesDecrypter = crypto_enc.Encrypter(
    crypto_enc.AES(
      crypto_enc.Key.fromUtf8(aesKeyHex),
      mode: crypto_enc.AESMode.cbc,
      padding: 'PKCS7',
    ),
  );
  return aesDecrypter.decrypt64(
    parts[2],
    iv: crypto_enc.IV.fromBase64(parts[1]),
  );
}

void main() {
  group('PanelPasswordEncryptor', () {
    test('decodes URL-encoded and base64-encoded cookie PEM', () {
      final rawB64 = base64.encode(utf8.encode(_testPublicKeyPem));
      final encodedCookie = '"${Uri.encodeComponent(rawB64)}"';
      final decoded = PanelPasswordEncryptor.decodeCookiePublicKey(
        encodedCookie,
      );
      expect(decoded, _testPublicKeyPem.trim());
    });

    test('preserves raw + character in unencoded base64 cookie', () {
      const pemWithPlusInBase64 =
          '-----BEGIN PUBLIC KEY-----\n?中\n-----END PUBLIC KEY-----';
      final rawB64 = base64.encode(utf8.encode(pemWithPlusInBase64));
      expect(rawB64.contains('+'), isTrue);
      final decoded = PanelPasswordEncryptor.decodeCookiePublicKey(rawB64);
      expect(decoded, pemWithPlusInBase64);
    });

    test('encrypts password compatible with 1Panel RSA+AES decrypt', () {
      final cipher = PanelPasswordEncryptor.encrypt(
        password: 'P@ssw0rd!中文#2026',
        publicKeyPem: _testPublicKeyPem,
      );
      final decrypted = _decryptPanelPassword(cipher, _testPrivateKeyPem);
      expect(decrypted, 'P@ssw0rd!中文#2026');
    });

    test('rejects invalid PEM cookie', () {
      final invalidCookie = base64.encode(utf8.encode('not-a-pem'));
      expect(
        () => PanelPasswordEncryptor.decodeCookiePublicKey(invalidCookie),
        throwsFormatException,
      );
    });
  });

  group('PanelSessionClient', () {
    late HttpServer server;
    late Uri baseUri;

    setUp(() async {
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      baseUri = Uri.parse('http://127.0.0.1:${server.port}');
    });

    tearDown(() async {
      await server.close(force: true);
    });

    Future<Map<String, dynamic>> readJsonBody(HttpRequest request) async {
      final text = await utf8.decoder.bind(request).join();
      if (text.isEmpty) return const <String, dynamic>{};
      return Map<String, dynamic>.from(jsonDecode(text) as Map);
    }

    void writeJson(
      HttpRequest request,
      Object? data, {
      int envelopeCode = 200,
      String message = '',
      List<String> setCookies = const <String>[],
    }) {
      request.response.statusCode = 200;
      request.response.headers.contentType = ContentType.json;
      for (final cookie in setCookies) {
        request.response.headers.add(HttpHeaders.setCookieHeader, cookie);
      }
      request.response.write(
        jsonEncode(<String, dynamic>{
          'code': envelopeCode,
          'message': message,
          'data': data,
        }),
      );
    }

    test('handles login -> MFA -> MFA bind/unbind -> Passkey CRUD -> logout',
        () async {
      var mfaEnabled = false;
      var passkeyBeginCalled = false;
      String? capturedCsrfOnPost;
      String? capturedEntranceHeader;
      String? capturedPasskeySessionHeader;
      final passkeys = <Map<String, dynamic>>[
        <String, dynamic>{
          'id': 'cred-1',
          'name': 'MacBook Touch ID',
          'createdAt': '2026-11-28 10:00:00',
          'lastUsedAt': '',
        },
      ];

      server.listen((request) async {
        final path = request.uri.path;
        final pubB64 = base64.encode(utf8.encode(_testPublicKeyPem));
        final setPubCookie = 'panel_public_key="$pubB64"; Path=/';

        if (request.method == 'GET' && path == '/api/v2/core/auth/setting') {
          writeJson(
            request,
            <String, dynamic>{
              'needCaptcha': true,
              'passkeySetting': true,
            },
            setCookies: [setPubCookie],
          );
        } else if (request.method == 'GET' &&
            path == '/api/v2/core/auth/captcha') {
          writeJson(request, <String, dynamic>{
            'captchaID': 'cap-123',
            'imagePath': 'data:image/png;base64,${base64.encode([1, 2, 3])}',
          });
        } else if (request.method == 'POST' &&
            path == '/api/v2/core/auth/login') {
          capturedEntranceHeader = request.headers.value('EntranceCode');
          final body = await readJsonBody(request);
          final plain = _decryptPanelPassword(
            body['password'] as String,
            _testPrivateKeyPem,
          );
          if (body['name'] != 'admin' ||
              plain != 'secret-123' ||
              body['captcha'] != 'abcd' ||
              body['captchaID'] != 'cap-123') {
            writeJson(request, null, envelopeCode: 401, message: 'ErrAuth');
          } else {
            writeJson(request, <String, dynamic>{
              'name': 'admin',
              'mfaStatus': 'enable',
              'mfaSession': 'mfa-sess-1',
            });
          }
        } else if (request.method == 'POST' &&
            path == '/api/v2/core/auth/mfalogin') {
          final body = await readJsonBody(request);
          if (body['sessionId'] == 'mfa-sess-1' && body['code'] == '654321') {
            writeJson(
              request,
              <String, dynamic>{'name': 'admin', 'role': 'ADMIN'},
              setCookies: [
                'psession=sess-token-xyz; Path=/; HttpOnly',
                'pcsrftoken=csrf-token-xyz; Path=/',
              ],
            );
          } else {
            writeJson(request, null, envelopeCode: 401, message: 'ErrMFA');
          }
        } else if (path == '/api/v2/core/auth/current') {
          if (!(request.headers.value('Cookie') ?? '')
              .contains('psession=sess-token-xyz')) {
            writeJson(request, null, envelopeCode: 401, message: 'unauthorized');
          } else {
            writeJson(request, <String, dynamic>{
              'name': 'admin',
              'mfaStatus': mfaEnabled ? 'Enable' : 'Disable',
              'mfaInterval': 30,
            });
          }
        } else if (path == '/api/v2/core/auth/mfa') {
          capturedCsrfOnPost = request.headers.value('X-CSRF-Token');
          writeJson(request, <String, dynamic>{
            'secret': 'JBSWY3DPEHPK3PXP',
            'qrImage': 'data:image/png;base64,${base64.encode([9, 8, 7])}',
          });
        } else if (path == '/api/v2/core/auth/mfa/bind') {
          final body = await readJsonBody(request);
          if (body['secret'] == 'JBSWY3DPEHPK3PXP' &&
              body['code'] == '112233') {
            mfaEnabled = true;
            writeJson(request, null);
          } else {
            writeJson(request, null, envelopeCode: 500, message: 'invalid');
          }
        } else if (path == '/api/v2/core/auth/mfa/close') {
          mfaEnabled = false;
          writeJson(request, null);
        } else if (path == '/api/v2/core/auth/passkey/list') {
          writeJson(request, passkeys);
        } else if (path == '/api/v2/core/auth/passkey/register/begin') {
          passkeyBeginCalled = true;
          writeJson(request, <String, dynamic>{
            'sessionId': 'pk-sess-99',
            'publicKey': <String, dynamic>{
              'challenge': 'Y2hhbGxlbmdl',
              'rp': <String, dynamic>{'id': 'panel.example.com', 'name': '1Panel'},
              'user': <String, dynamic>{
                'id': 'dXNlcg',
                'name': 'admin',
                'displayName': 'admin',
              },
            },
          });
        } else if (path == '/api/v2/core/auth/passkey/register/finish') {
          capturedPasskeySessionHeader =
              request.headers.value('Passkey-Session');
          passkeys.add(<String, dynamic>{
            'id': 'cred-2',
            'name': 'iPhone Face ID',
            'createdAt': '2026-11-28 10:05:00',
            'lastUsedAt': '',
          });
          writeJson(request, null);
        } else if (path == '/api/v2/core/auth/passkey/del') {
          final body = await readJsonBody(request);
          passkeys.removeWhere((e) => e['id'] == body['id']);
          writeJson(request, null);
        } else if (path == '/api/v2/core/auth/logout') {
          writeJson(
            request,
            null,
            setCookies: ['psession=; Path=/; Max-Age=0'],
          );
        } else {
          request.response.statusCode = 404;
        }
        await request.response.close();
      });

      final client = PanelSessionClient(baseUrl: baseUri.toString());
      addTearDown(client.close);

      final meta = await client.fetchLoginMeta();
      expect(meta.needCaptcha, isTrue);
      expect(meta.passkeySetting, isTrue);
      expect(meta.hasPublicKey, isTrue);

      final captcha = await client.fetchCaptcha();
      expect(captcha?.captchaId, 'cap-123');
      expect(captcha?.imagePath, startsWith('data:image/png;base64,'));

      final loginStep1 = await client.login(
        username: 'admin',
        password: 'secret-123',
        captcha: 'abcd',
        captchaId: 'cap-123',
        entranceCode: 'gate99',
      );
      expect(loginStep1.authenticated, isFalse);
      expect(loginStep1.mfaRequired, isTrue);
      expect(loginStep1.mfaSession, 'mfa-sess-1');
      expect(
        capturedEntranceHeader,
        base64.encode(utf8.encode('gate99')),
      );

      final loginStep2 = await client.completeMfaLogin(
        sessionId: loginStep1.mfaSession!,
        code: '654321',
      );
      expect(loginStep2.authenticated, isTrue);
      expect(client.hasSessionCookie, isTrue);

      final userBefore = await client.getCurrentUser();
      expect(userBefore.name, 'admin');
      expect(userBefore.mfaEnabled, isFalse);

      final setup = await client.loadMfaSetup();
      expect(capturedCsrfOnPost, 'csrf-token-xyz');
      expect(setup.secret, 'JBSWY3DPEHPK3PXP');

      await client.bindMfa(secret: setup.secret, code: '112233');
      expect((await client.getCurrentUser()).mfaEnabled, isTrue);

      await client.closeMfa();
      expect((await client.getCurrentUser()).mfaEnabled, isFalse);

      final list1 = await client.listPasskeys();
      expect(list1.map((e) => e.id), ['cred-1']);

      final begin = await client.beginPasskeyRegister('iPhone Face ID');
      expect(passkeyBeginCalled, isTrue);
      expect(begin.sessionId, 'pk-sess-99');

      await client.finishPasskeyRegister(
        sessionId: begin.sessionId!,
        credential: <String, dynamic>{'id': 'cred-2'},
      );
      expect(capturedPasskeySessionHeader, 'pk-sess-99');

      final list2 = await client.listPasskeys();
      expect(list2.map((e) => e.id), ['cred-1', 'cred-2']);

      await client.deletePasskey('cred-1');
      final list3 = await client.listPasskeys();
      expect(list3.map((e) => e.id), ['cred-2']);

      await client.logout();
      expect(client.hasSessionCookie, isFalse);
    });

    test('generateApiKey returns issued key and rejects empty payload',
        () async {
      var returnEmpty = false;
      server.listen((request) async {
        if (request.method == 'POST' &&
            request.uri.path == '/api/v2/core/auth/api/generate') {
          writeJson(request, returnEmpty ? '' : 'api-key-xyz');
        } else {
          request.response.statusCode = 404;
        }
        await request.response.close();
      });

      final client = PanelSessionClient(baseUrl: baseUri.toString());
      addTearDown(client.close);

      expect(await client.generateApiKey(), 'api-key-xyz');

      returnEmpty = true;
      await expectLater(
        client.generateApiKey,
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            '面板未返回 API 密钥',
          ),
        ),
      );
    });

    test('updateCurrentUser posts the profile map and returns parsed data',
        () async {
      String? capturedMethod;
      String? capturedPath;
      Map<String, dynamic>? capturedBody;
      server.listen((request) async {
        if (request.uri.path == '/api/v2/core/auth/current/update') {
          capturedMethod = request.method;
          capturedPath = request.uri.path;
          capturedBody = await readJsonBody(request);
          writeJson(request, <String, dynamic>{'name': 'admin-new'});
        } else {
          request.response.statusCode = 404;
        }
        await request.response.close();
      });

      final client = PanelSessionClient(baseUrl: baseUri.toString());
      addTearDown(client.close);

      final updated = await client.updateCurrentUser(
        <String, dynamic>{'name': 'admin-new'},
      );

      expect(capturedMethod, 'POST');
      expect(capturedPath, '/api/v2/core/auth/current/update');
      expect(capturedBody, <String, dynamic>{'name': 'admin-new'});
      expect(updated['name'], 'admin-new');
    });

    test('fetchCaptcha unwraps structured captcha payload', () async {
      late String requestMethod;
      late String requestPath;
      server.listen((request) async {
        requestMethod = request.method;
        requestPath = request.uri.path;
        if (requestPath == '/api/v2/core/auth/captcha') {
          writeJson(request, <String, dynamic>{
            'captchaId': 'captcha-1',
            'image': 'YmFzZTY0',
            'path': '/captcha.png',
          });
        } else {
          request.response.statusCode = 404;
        }
        await request.response.close();
      });

      final client = PanelSessionClient(baseUrl: baseUri.toString());
      addTearDown(client.close);

      final captcha = await client.fetchCaptcha();

      expect(requestMethod, 'GET');
      expect(requestPath, '/api/v2/core/auth/captcha');
      expect(captcha?.captchaId, 'captcha-1');
      expect(captcha?.base64, 'YmFzZTY0');
      expect(captcha?.imagePath, '/captcha.png');
    });

    test('logout posts to /core/auth/logout with empty payload', () async {
      String? logoutMethod;
      String? logoutPath;
      String? logoutBody;
      server.listen((request) async {
        final path = request.uri.path;
        if (path == '/api/v2/core/auth/setting') {
          writeJson(
            request,
            <String, dynamic>{'needCaptcha': false},
            setCookies: <String>['psession=sess-1; Path=/'],
          );
        } else if (path == '/api/v2/core/auth/logout') {
          logoutMethod = request.method;
          logoutPath = path;
          final text = await utf8.decoder.bind(request).join();
          logoutBody = text.isEmpty ? null : text;
          writeJson(request, null);
        } else {
          request.response.statusCode = 404;
        }
        await request.response.close();
      });

      final client = PanelSessionClient(baseUrl: baseUri.toString());
      addTearDown(client.close);

      await client.fetchLoginMeta();
      expect(client.hasSessionCookie, isTrue);

      final revoked = await client.logout();

      expect(logoutMethod, 'POST');
      expect(logoutPath, '/api/v2/core/auth/logout');
      expect(logoutBody, isNull);
      expect(revoked, isTrue);
      expect(client.hasSessionCookie, isFalse);
    });

    test('passkey login begins and finishes with session cookie', () async {
      String? capturedSessionHeader;
      server.listen((request) async {
        final path = request.uri.path;
        if (path == '/api/v2/core/auth/passkey/begin') {
          writeJson(request, <String, dynamic>{
            'sessionId': 'pk-login-sess',
            'publicKey': <String, dynamic>{
              'challenge': 'challenge-value',
              'rpId': '127.0.0.1',
            },
          });
        } else if (path == '/api/v2/core/auth/passkey/finish') {
          capturedSessionHeader = request.headers.value('Passkey-Session');
          writeJson(
            request,
            <String, dynamic>{'name': 'admin', 'role': 'ADMIN'},
            setCookies: [
              'psession=sess-token-xyz; Path=/; HttpOnly',
              'pcsrftoken=csrf-token-xyz; Path=/',
            ],
          );
        } else {
          request.response.statusCode = 404;
        }
        await request.response.close();
      });

      final client = PanelSessionClient(baseUrl: baseUri.toString());
      addTearDown(client.close);

      final begin = await client.beginPasskeyLogin();
      expect(begin.sessionId, 'pk-login-sess');
      expect(begin.publicKey, isA<Map>());

      final login = await client.finishPasskeyLogin(
        sessionId: begin.sessionId!,
        credential: <String, dynamic>{'id': 'cred-login'},
      );
      expect(login.authenticated, isTrue);
      expect(capturedSessionHeader, 'pk-login-sess');
      expect(client.hasSessionCookie, isTrue);
    });

    test('parses panel language and refuses plaintext or browser-runtime login',
        () async {
      server.listen((request) async {
        if (request.uri.path == '/api/v2/core/auth/setting') {
          writeJson(request, <String, dynamic>{
            'needCaptcha': false,
            'passkeySetting': false,
            'language': 'en',
          });
        } else {
          request.response.statusCode = 404;
        }
        await request.response.close();
      });

      final nativeClient = PanelSessionClient(baseUrl: baseUri.toString());
      addTearDown(nativeClient.close);

      final meta = await nativeClient.fetchLoginMeta();
      expect(meta.language, 'en');
      expect(meta.hasPublicKey, isFalse);

      await expectLater(
        () => nativeClient.login(username: 'admin', password: 'secret'),
        throwsA(
          isA<PanelSessionException>().having(
            (e) => e.message,
            'message',
            contains('公钥'),
          ),
        ),
      );

      final webClient = PanelSessionClient(
        baseUrl: baseUri.toString(),
        isBrowserRuntime: true,
      );
      addTearDown(webClient.close);
      await expectLater(
        webClient.fetchLoginMeta,
        throwsA(
          isA<PanelSessionException>().having(
            (e) => e.message,
            'message',
            contains('Web 端'),
          ),
        ),
      );
    });

    test('blocks HTTP redirects and discards stale Set-Cookie after logout',
        () async {
      final delayedArrived = Completer<void>();
      final delayedRelease = Completer<void>();

      server.listen((request) async {
        final path = request.uri.path;
        if (path == '/api/v2/core/auth/setting') {
          request.response.statusCode = 302;
          request.response.headers.set('Location', 'http://evil.example.com/');
        } else if (path == '/api/v2/core/auth/mfa') {
          if (!delayedArrived.isCompleted) delayedArrived.complete();
          await delayedRelease.future;
          request.response.statusCode = 200;
          request.response.headers.contentType = ContentType.json;
          request.response.headers.add(
            HttpHeaders.setCookieHeader,
            'psession=stale-restored; Path=/',
          );
          request.response.write(jsonEncode({
            'code': 200,
            'message': '',
            'data': {'secret': 'ABC', 'qrImage': 'data:image/png;base64,AQID'},
          }));
        } else {
          request.response.statusCode = 404;
        }
        await request.response.close();
      });
      addTearDown(() {
        if (!delayedRelease.isCompleted) delayedRelease.complete();
      });

      final client = PanelSessionClient(baseUrl: baseUri.toString());
      addTearDown(client.close);

      await expectLater(
        client.fetchLoginMeta,
        throwsA(
          isA<PanelSessionException>().having(
            (e) => e.serverKey,
            'serverKey',
            'ErrSessionRedirect',
          ),
        ),
      );

      final pendingMfa = client.loadMfaSetup();
      await delayedArrived.future;
      await client.logout();
      delayedRelease.complete();
      await pendingMfa;
      expect(client.hasSessionCookie, isFalse);
    });
  });
}
