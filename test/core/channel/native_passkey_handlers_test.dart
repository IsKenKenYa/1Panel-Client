import 'package:flutter/services.dart' show MissingPluginException;
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/core/channel/native_passkey_handlers.dart';
import 'package:onepanel_client/core/config/api_config.dart';
import 'package:onepanel_client/core/network/network_exceptions.dart';
import 'package:onepanel_client/core/network/panel_session_client.dart';
import 'package:onepanel_client/core/services/passkey_service.dart';
import 'package:onepanel_client/data/models/auth_models.dart'
    show CaptchaData, PasskeyBeginResponse;
import 'package:onepanel_client/data/models/setting_models.dart'
    show PasskeyInfo;
import 'package:passkeys/types.dart' show PasskeyAuthCancelledException;

class _FakePanelSessionClient extends PanelSessionClient {
  _FakePanelSessionClient({
    required this.server,
    required this.entrance,
    this.eventLog,
  }) : super(
          baseUrl: server.url,
          allowInsecureTls: server.allowInsecureTls,
          defaultEntrance: entrance,
          isBrowserRuntime: false,
        );

  final ApiConfig server;
  final String? entrance;
  final List<String>? eventLog;

  bool closed = false;
  int fetchLoginMetaCalls = 0;
  int fetchCaptchaCalls = 0;
  int logoutCalls = 0;

  PanelLoginMeta loginMeta = const PanelLoginMeta(
    needCaptcha: false,
    passkeySetting: true,
    hasPublicKey: true,
    language: 'zh',
  );
  List<CaptchaData?> captchaResponses = <CaptchaData?>[];
  PanelCurrentUserInfo currentUser = const PanelCurrentUserInfo(
    name: 'admin',
    mfaEnabled: false,
    mfaInterval: 30,
  );
  Object? getCurrentUserError;
  List<PasskeyInfo> passkeys = const <PasskeyInfo>[];
  Object? listPasskeysError;

  Map<String, Object?>? lastLoginArgs;
  Future<PanelSessionLoginResult> Function({
    required String username,
    required String password,
    required String language,
    String? captcha,
    String? captchaId,
    String? entranceCode,
  })? onLogin;

  String? lastMfaSessionId;
  String? lastMfaCode;
  String? lastMfaEntranceCode;
  Future<PanelSessionLoginResult> Function({
    required String sessionId,
    required String code,
    String? entranceCode,
  })? onCompleteMfaLogin;

  PasskeyBeginResponse passkeyLoginBegin = const PasskeyBeginResponse(
    sessionId: 'pk-login-session',
    publicKey: <String, dynamic>{
      'challenge': 'Y2hhbGxlbmdlLWxvZ2lu',
      'rpId': 'panel.example.test',
      'allowCredentials': <dynamic>[],
    },
  );
  String? lastFinishPasskeyLoginSessionId;
  Map<String, dynamic>? lastFinishPasskeyLoginCredential;
  Future<PanelSessionLoginResult> Function({
    required String sessionId,
    required Map<String, dynamic> credential,
  })? onFinishPasskeyLogin;

  String? lastRegisterPasskeyName;
  PasskeyBeginResponse passkeyRegisterBegin = const PasskeyBeginResponse(
    sessionId: 'pk-register-session',
    publicKey: <String, dynamic>{
      'challenge': 'Y2hhbGxlbmdlLXJlZw',
      'rp': <String, dynamic>{'id': 'panel.example.test', 'name': ''},
      'user': <String, dynamic>{
        'id': 'dXNlci0x',
        'name': 'admin',
        'displayName': '',
      },
      'pubKeyCredParams': <Map<String, dynamic>>[
        <String, dynamic>{'type': 'public-key', 'alg': -7},
      ],
      'authenticatorSelection': <String, dynamic>{
        'userVerification': 'required',
      },
      'excludeCredentials': <Map<String, dynamic>>[
        <String, dynamic>{'type': 'public-key', 'id': 'ZXhpc3Rpbmc'},
      ],
    },
  );
  String? lastFinishPasskeyRegisterSessionId;
  Map<String, dynamic>? lastFinishPasskeyRegisterCredential;
  Future<void> Function({
    required String sessionId,
    required Map<String, dynamic> credential,
  })? onFinishPasskeyRegister;

  final List<String> deletedPasskeyIds = <String>[];
  Future<void> Function(String id)? onDeletePasskey;

  @override
  Future<PanelLoginMeta> fetchLoginMeta() async {
    fetchLoginMetaCalls++;
    eventLog?.add('fetchLoginMeta');
    return loginMeta;
  }

  @override
  Future<CaptchaData?> fetchCaptcha() async {
    fetchCaptchaCalls++;
    eventLog?.add('fetchCaptcha');
    if (captchaResponses.isEmpty) {
      return null;
    }
    if (captchaResponses.length == 1) {
      return captchaResponses.first;
    }
    return captchaResponses.removeAt(0);
  }

  @override
  Future<PanelSessionLoginResult> login({
    required String username,
    required String password,
    String language = 'zh',
    String? captcha,
    String? captchaId,
    String? entranceCode,
  }) async {
    eventLog?.add('login');
    lastLoginArgs = <String, Object?>{
      'username': username,
      'password': password,
      'language': language,
      'captcha': captcha,
      'captchaId': captchaId,
      'entranceCode': entranceCode,
    };
    final handler = onLogin;
    if (handler != null) {
      return handler(
        username: username,
        password: password,
        language: language,
        captcha: captcha,
        captchaId: captchaId,
        entranceCode: entranceCode,
      );
    }
    return PanelSessionLoginResult(
      authenticated: true,
      mfaRequired: false,
      username: username,
    );
  }

  @override
  Future<PanelSessionLoginResult> completeMfaLogin({
    required String sessionId,
    required String code,
    String? entranceCode,
  }) async {
    eventLog?.add('completeMfaLogin');
    lastMfaSessionId = sessionId;
    lastMfaCode = code;
    lastMfaEntranceCode = entranceCode;
    final handler = onCompleteMfaLogin;
    if (handler != null) {
      return handler(
        sessionId: sessionId,
        code: code,
        entranceCode: entranceCode,
      );
    }
    return const PanelSessionLoginResult(
      authenticated: true,
      mfaRequired: false,
      username: 'admin',
    );
  }

  @override
  Future<PasskeyBeginResponse> beginPasskeyLogin() async {
    eventLog?.add('beginPasskeyLogin');
    return passkeyLoginBegin;
  }

  @override
  Future<PanelSessionLoginResult> finishPasskeyLogin({
    required String sessionId,
    required Map<String, dynamic> credential,
  }) async {
    eventLog?.add('finishPasskeyLogin');
    lastFinishPasskeyLoginSessionId = sessionId;
    lastFinishPasskeyLoginCredential = credential;
    final handler = onFinishPasskeyLogin;
    if (handler != null) {
      return handler(sessionId: sessionId, credential: credential);
    }
    return const PanelSessionLoginResult(
      authenticated: true,
      mfaRequired: false,
      username: 'admin',
    );
  }

  @override
  Future<PanelCurrentUserInfo> getCurrentUser() async {
    eventLog?.add('getCurrentUser');
    final error = getCurrentUserError;
    if (error != null) {
      throw error;
    }
    return currentUser;
  }

  @override
  Future<List<PasskeyInfo>> listPasskeys() async {
    eventLog?.add('listPasskeys');
    final error = listPasskeysError;
    if (error != null) {
      throw error;
    }
    return List<PasskeyInfo>.unmodifiable(passkeys);
  }

  @override
  Future<PasskeyBeginResponse> beginPasskeyRegister(String name) async {
    eventLog?.add('beginPasskeyRegister');
    lastRegisterPasskeyName = name;
    return passkeyRegisterBegin;
  }

  @override
  Future<void> finishPasskeyRegister({
    required String sessionId,
    required Map<String, dynamic> credential,
  }) async {
    eventLog?.add('finishPasskeyRegister');
    lastFinishPasskeyRegisterSessionId = sessionId;
    lastFinishPasskeyRegisterCredential = credential;
    final handler = onFinishPasskeyRegister;
    if (handler != null) {
      await handler(sessionId: sessionId, credential: credential);
    }
  }

  @override
  Future<void> deletePasskey(String id) async {
    eventLog?.add('deletePasskey');
    deletedPasskeyIds.add(id);
    final handler = onDeletePasskey;
    if (handler != null) {
      await handler(id);
    }
  }

  @override
  Future<bool> logout() async {
    logoutCalls++;
    eventLog?.add('logout');
    return true;
  }

  @override
  void close() {
    closed = true;
    super.close();
  }
}

class _FakePasskeyService extends PasskeyService {
  _FakePasskeyService({
    this.availability = const PasskeyAvailabilityResult.supported(),
    this.associated = true,
    this.eventLog,
  });

  PasskeyAvailabilityResult availability;
  bool associated;
  final List<String>? eventLog;
  Map<String, dynamic>? authCredentialResult;
  Object? authError;
  Map<String, dynamic>? registerCredentialResult;

  Map<String, dynamic>? lastAuthenticatePublicKey;
  Map<String, dynamic>? lastRegisterPublicKey;

  @override
  bool hasRelyingPartyAssociation(String serverUrl) => associated;

  @override
  Future<PasskeyAvailabilityResult> getAvailabilityForServer(
    String serverUrl,
  ) async =>
      availability;

  @override
  Future<Map<String, dynamic>> authenticateCredential(
    Map<String, dynamic> publicKey,
  ) async {
    eventLog?.add('authenticateCredential');
    lastAuthenticatePublicKey = Map<String, dynamic>.from(publicKey);
    final error = authError;
    if (error != null) {
      throw error;
    }
    return authCredentialResult ??
        <String, dynamic>{
          'id': 'cred-auth-1',
          'rawId': 'Y3JlZC1hdXRoLTE',
          'type': 'public-key',
          'response': <String, dynamic>{
            'clientDataJSON': 'Y2xpZW50',
            'authenticatorData': 'YXV0aA',
            'signature': 'c2ln',
          },
        };
  }

  @override
  Future<Map<String, dynamic>> registerCredential(
    Map<String, dynamic> publicKey,
  ) async {
    eventLog?.add('registerCredential');
    lastRegisterPublicKey = Map<String, dynamic>.from(publicKey);
    return registerCredentialResult ??
        <String, dynamic>{
          'id': 'cred-reg-1',
          'rawId': 'Y3JlZC1yZWctMQ',
          'type': 'public-key',
          'response': <String, dynamic>{
            'clientDataJSON': 'Y2xpZW50',
            'attestationObject': 'YXR0ZXN0',
          },
        };
  }
}

ApiConfig _makeServer({
  String id = 'srv-1',
  String name = 'Panel Primary',
  String url = 'https://panel.example.test',
  bool allowInsecureTls = false,
  String panelType = ApiConfig.onePanelType,
}) {
  return ApiConfig(
    id: id,
    name: name,
    url: url,
    apiKey: 'TEST_TOKEN',
    allowInsecureTls: allowInsecureTls,
    panelType: panelType,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ApiConfig currentServer;
  late String? securityEntrance;
  late List<String> eventLog;
  late List<_FakePanelSessionClient> createdClients;
  late _FakePasskeyService passkeyService;
  void Function(_FakePanelSessionClient client)? configureClient;

  setUp(() {
    currentServer = _makeServer();
    securityEntrance = 'safe-entry';
    eventLog = <String>[];
    createdClients = <_FakePanelSessionClient>[];
    passkeyService = _FakePasskeyService(eventLog: eventLog);
    configureClient = null;

    NativePasskeyHandlers.currentServerLoader = () async => currentServer;
    NativePasskeyHandlers.securityEntranceLoader = (_) async => securityEntrance;
    NativePasskeyHandlers.sessionClientFactory = (server, entrance) {
      final client = _FakePanelSessionClient(
        server: server,
        entrance: entrance,
        eventLog: eventLog,
      );
      configureClient?.call(client);
      createdClients.add(client);
      return client;
    };
    NativePasskeyHandlers.passkeyServiceFactory = () => passkeyService;
  });

  tearDown(NativePasskeyHandlers.resetForTesting);

  group('method routing', () {
    test('handles matches all 8 methods and rejects unknown methods', () {
      const expectedMethods = <String>{
        'getNativePasskeyState',
        'refreshNativePanelCaptcha',
        'signInNativePanelPassword',
        'verifyNativePanelMfa',
        'signInNativeWithPasskey',
        'registerNativePasskey',
        'deleteNativePasskey',
        'signOutNativePanelSession',
      };

      expect(NativePasskeyHandlers.methods, equals(expectedMethods));
      for (final method in expectedMethods) {
        expect(NativePasskeyHandlers.handles(method), isTrue);
      }
      expect(NativePasskeyHandlers.handles('unknown'), isFalse);
      expect(NativePasskeyHandlers.handles(''), isFalse);
    });

    test('dispatch throws MissingPluginException for unknown method', () async {
      await expectLater(
        NativePasskeyHandlers.dispatch('unknown', null),
        throwsA(isA<MissingPluginException>()),
      );
    });
  });

  group('getNativePasskeyState', () {
    test('returns all 24 flat keys with expected metadata before login', () async {
      configureClient = (client) {
        client.loginMeta = const PanelLoginMeta(
          needCaptcha: true,
          passkeySetting: true,
          hasPublicKey: true,
          language: 'zh',
        );
        client.captchaResponses = <CaptchaData?>[
          const CaptchaData(
            captchaId: 'cap-01',
            base64: 'data:image/png;base64,TEST_CAPTCHA',
          ),
        ];
      };
      passkeyService = _FakePasskeyService(
        availability: const PasskeyAvailabilityResult.unsupported(
          'Apple 客户端未声明面板域名 Associated Domains',
          issueCode: PasskeyIssueCode.appleAssociatedDomain,
        ),
        associated: false,
        eventLog: eventLog,
      );

      final state = await NativePasskeyHandlers.dispatch(
        'getNativePasskeyState',
        null,
      );

      const expectedKeys = <String>{
        'serverId',
        'serverName',
        'serverUrl',
        'securityEntrance',
        'isOnePanel',
        'isHttps',
        'isTrustedHttps',
        'sessionSupported',
        'passkeySetting',
        'passkeySupported',
        'passkeyLoginAvailable',
        'canRegisterPasskey',
        'availabilityReason',
        'issueCode',
        'needsCaptcha',
        'captchaId',
        'captchaImage',
        'sessionActive',
        'mfaRequired',
        'mfaPendingSessionId',
        'userName',
        'mfaEnabled',
        'mfaInterval',
        'passkeysSupported',
        'passkeyLoadError',
        'passkeys',
      };

      expect(state.keys.toSet(), equals(expectedKeys));
      expect(state.length, 26);
      expect(state['serverId'], 'srv-1');
      expect(state['serverName'], 'Panel Primary');
      expect(state['serverUrl'], 'https://panel.example.test');
      expect(state['securityEntrance'], 'safe-entry');
      expect(state['isOnePanel'], isTrue);
      expect(state['isHttps'], isTrue);
      expect(state['isTrustedHttps'], isTrue);
      expect(state['sessionSupported'], isTrue);
      expect(state['passkeySetting'], isTrue);
      expect(state['passkeySupported'], isFalse);
      expect(state['passkeyLoginAvailable'], isFalse);
      expect(state['canRegisterPasskey'], isFalse);
      expect(
        state['availabilityReason'],
        'Apple 客户端未声明面板域名 Associated Domains',
      );
      expect(state['issueCode'], 'appleAssociatedDomain');
      expect(state['needsCaptcha'], isTrue);
      expect(state['captchaId'], 'cap-01');
      expect(state['captchaImage'], 'data:image/png;base64,TEST_CAPTCHA');
      expect(state['sessionActive'], isFalse);
      expect(state['mfaRequired'], isFalse);
      expect(state['mfaPendingSessionId'], '');
      expect(state['userName'], '');
      expect(state['mfaEnabled'], isFalse);
      expect(state['mfaInterval'], 30);
      expect(state['passkeysSupported'], isTrue);
      expect(state['passkeyLoadError'], '');
      expect(state['passkeys'], isEmpty);
    });

    test('keeps authenticated session alive when listPasskeys returns 500 and recovers on retry', () async {
      configureClient = (client) {
        client.currentUser = const PanelCurrentUserInfo(
          name: 'panel-admin',
          mfaEnabled: true,
          mfaInterval: 30,
        );
        client.listPasskeysError = const PanelSessionException(
          'Internal server error',
          code: 500,
          serverKey: 'ErrInternalServer',
        );
      };

      final signedIn = await NativePasskeyHandlers.dispatch(
        'signInNativePanelPassword',
        <String, Object?>{
          'username': 'panel-admin',
          'password': 'TEST_PASSWORD',
        },
      );

      final client = createdClients.single;
      expect(client.logoutCalls, 0);
      expect(signedIn['sessionActive'], isTrue);
      expect(signedIn['userName'], 'panel-admin');
      expect(signedIn['mfaEnabled'], isTrue);
      expect(signedIn['passkeysSupported'], isTrue);
      expect(signedIn['passkeyLoadError'], 'Internal server error');
      expect(signedIn['passkeys'], isEmpty);

      // 独立刷新后 Passkey 列表接口恢复，保留会话并清空 passkeyLoadError。
      client.listPasskeysError = null;
      client.passkeys = const <PasskeyInfo>[
        PasskeyInfo(
          id: 'pk-recovered',
          name: 'Recovered Key',
          createdAt: '2026-12-20 08:00:00',
          lastUsedAt: '',
        ),
      ];
      final retried = await NativePasskeyHandlers.dispatch(
        'getNativePasskeyState',
        null,
      );
      expect(client.logoutCalls, 0);
      expect(retried['sessionActive'], isTrue);
      expect(retried['passkeyLoadError'], '');
      expect(retried['passkeys'], hasLength(1));
    });

    test('marks passkeysSupported false on 404/501 without error and logs out on 401 during hydration', () async {
      configureClient = (client) {
        client.listPasskeysError = const PanelSessionException(
          'Not Found',
          code: 404,
        );
      };

      final legacyState = await NativePasskeyHandlers.dispatch(
        'signInNativePanelPassword',
        <String, Object?>{
          'username': 'admin',
          'password': 'TEST_PASSWORD',
        },
      );
      expect(legacyState['sessionActive'], isTrue);
      expect(legacyState['passkeysSupported'], isFalse);
      expect(legacyState['passkeyLoadError'], '');
      expect(createdClients.single.logoutCalls, 0);

      // 401 鉴权失败仍触发会话清理与注销。
      createdClients.single.listPasskeysError = const PanelSessionException(
        'Unauthorized',
        code: 401,
        serverKey: 'ErrUnAuthorized',
      );
      await expectLater(
        NativePasskeyHandlers.dispatch(
          'signInNativePanelPassword',
          <String, Object?>{
            'username': 'admin',
            'password': 'TEST_PASSWORD',
          },
        ),
        throwsA(isA<PanelSessionException>()),
      );
      expect(createdClients.single.logoutCalls, 1);
    });

    test('resets sessionActive and passkeys on 401 or AuthException', () async {
      configureClient = (client) {
        client.passkeys = const <PasskeyInfo>[
          PasskeyInfo(
            id: 'pk-1',
            name: 'MacBook',
            createdAt: '2026-12-01 10:00:00',
            lastUsedAt: '2026-12-02 12:00:00',
          ),
        ];
      };

      final signedIn = await NativePasskeyHandlers.dispatch(
        'signInNativePanelPassword',
        <String, Object?>{
          'username': 'admin',
          'password': 'TEST_PASSWORD',
        },
      );
      expect(signedIn['sessionActive'], isTrue);
      expect(signedIn['passkeys'], hasLength(1));

      createdClients.single.getCurrentUserError = const PanelSessionException(
        '会话已过期',
        code: 401,
        serverKey: 'ErrUnAuthorized',
      );
      final after401 = await NativePasskeyHandlers.dispatch(
        'getNativePasskeyState',
        null,
      );
      expect(after401['sessionActive'], isFalse);
      expect(after401['userName'], '');
      expect(after401['passkeys'], isEmpty);
      expect(after401['canRegisterPasskey'], isFalse);

      // 重新登录后验证 AuthException 同样清空本地会话状态。
      createdClients.single.getCurrentUserError = null;
      await NativePasskeyHandlers.dispatch(
        'signInNativePanelPassword',
        <String, Object?>{
          'username': 'admin',
          'password': 'TEST_PASSWORD',
        },
      );
      createdClients.single.getCurrentUserError = const AuthException(
        '鉴权失败',
        statusCode: 401,
      );
      final afterAuthError = await NativePasskeyHandlers.dispatch(
        'getNativePasskeyState',
        null,
      );
      expect(afterAuthError['sessionActive'], isFalse);
      expect(afterAuthError['passkeys'], isEmpty);
    });

    test('closes previous session client when server URL changes', () async {
      final firstState = await NativePasskeyHandlers.dispatch(
        'getNativePasskeyState',
        null,
      );
      expect(firstState['serverUrl'], 'https://panel.example.test');
      expect(createdClients, hasLength(1));
      final firstClient = createdClients.first;
      expect(firstClient.closed, isFalse);

      currentServer = _makeServer(
        id: 'srv-1',
        url: 'https://panel-b.example.test',
      );
      final secondState = await NativePasskeyHandlers.dispatch(
        'getNativePasskeyState',
        null,
      );

      expect(secondState['serverUrl'], 'https://panel-b.example.test');
      expect(createdClients, hasLength(2));
      expect(firstClient.closed, isTrue);
      expect(createdClients.last.closed, isFalse);
    });
  });

  group('untrusted transport confirmation', () {
    test('rejects HTTP login without confirmUntrusted and succeeds when confirmed', () async {
      currentServer = _makeServer(
        url: 'http://127.0.0.1:8080',
        allowInsecureTls: false,
      );

      final initialState = await NativePasskeyHandlers.dispatch(
        'getNativePasskeyState',
        null,
      );
      expect(initialState['isHttps'], isFalse);
      expect(initialState['isTrustedHttps'], isFalse);

      await expectLater(
        NativePasskeyHandlers.dispatch(
          'signInNativePanelPassword',
          <String, Object?>{
            'username': 'admin',
            'password': 'TEST_PASSWORD',
            'confirmUntrusted': false,
          },
        ),
        throwsA(isA<StateError>()),
      );
      expect(createdClients.single.lastLoginArgs, isNull);

      await expectLater(
        NativePasskeyHandlers.dispatch(
          'signInNativeWithPasskey',
          <String, Object?>{'confirmUntrusted': false},
        ),
        throwsA(isA<StateError>()),
      );
      expect(createdClients.single.lastFinishPasskeyLoginSessionId, isNull);

      final passwordState = await NativePasskeyHandlers.dispatch(
        'signInNativePanelPassword',
        <String, Object?>{
          'username': 'admin',
          'password': 'TEST_PASSWORD',
          'confirmUntrusted': true,
        },
      );
      expect(passwordState['sessionActive'], isTrue);

      final passkeyState = await NativePasskeyHandlers.dispatch(
        'signInNativeWithPasskey',
        <String, Object?>{'confirmUntrusted': true},
      );
      expect(passkeyState['sessionActive'], isTrue);
      expect(
        createdClients.single.lastFinishPasskeyLoginSessionId,
        'pk-login-session',
      );
    });

    test('rejects self-signed HTTPS login without confirmUntrusted and succeeds when confirmed', () async {
      currentServer = _makeServer(
        url: 'https://panel.example.test',
        allowInsecureTls: true,
      );

      final initialState = await NativePasskeyHandlers.dispatch(
        'getNativePasskeyState',
        null,
      );
      expect(initialState['isHttps'], isTrue);
      expect(initialState['isTrustedHttps'], isFalse);

      await expectLater(
        NativePasskeyHandlers.dispatch(
          'signInNativePanelPassword',
          <String, Object?>{
            'username': 'admin',
            'password': 'TEST_PASSWORD',
          },
        ),
        throwsA(isA<StateError>()),
      );

      await expectLater(
        NativePasskeyHandlers.dispatch('signInNativeWithPasskey', null),
        throwsA(isA<StateError>()),
      );

      final passwordState = await NativePasskeyHandlers.dispatch(
        'signInNativePanelPassword',
        <String, Object?>{
          'username': 'admin',
          'password': 'TEST_PASSWORD',
          'confirmUntrusted': true,
        },
      );
      expect(passwordState['sessionActive'], isTrue);

      final passkeyState = await NativePasskeyHandlers.dispatch(
        'signInNativeWithPasskey',
        <String, Object?>{'confirmUntrusted': true},
      );
      expect(passkeyState['sessionActive'], isTrue);
    });
  });

  group('password login and MFA verification', () {
    test('handles MFA challenge and hydrates session using cached mfaPendingSessionId', () async {
      configureClient = (client) {
        client.onLogin = ({
          required String username,
          required String password,
          required String language,
          String? captcha,
          String? captchaId,
          String? entranceCode,
        }) async {
          return PanelSessionLoginResult(
            authenticated: false,
            mfaRequired: true,
            mfaSession: 'mfa-pending-42',
            username: username,
          );
        };
        client.currentUser = const PanelCurrentUserInfo(
          name: 'panel-admin',
          mfaEnabled: true,
          mfaInterval: 60,
        );
        client.passkeys = const <PasskeyInfo>[
          PasskeyInfo(
            id: 'pk-mfa-1',
            name: 'Work Security Key',
            createdAt: '2026-12-01 09:00:00',
            lastUsedAt: '2026-12-20 10:30:00',
          ),
        ];
      };

      final loginState = await NativePasskeyHandlers.dispatch(
        'signInNativePanelPassword',
        <String, Object?>{
          'username': 'panel-admin',
          'password': 'TEST_PASSWORD',
        },
      );

      expect(loginState['sessionActive'], isFalse);
      expect(loginState['mfaRequired'], isTrue);
      expect(loginState['mfaPendingSessionId'], 'mfa-pending-42');
      expect(loginState['passkeys'], isEmpty);

      final verifiedState = await NativePasskeyHandlers.dispatch(
        'verifyNativePanelMfa',
        <String, Object?>{'code': '654321'},
      );

      final client = createdClients.single;
      expect(client.lastMfaSessionId, 'mfa-pending-42');
      expect(client.lastMfaCode, '654321');
      expect(verifiedState['sessionActive'], isTrue);
      expect(verifiedState['mfaRequired'], isFalse);
      expect(verifiedState['mfaPendingSessionId'], '');
      expect(verifiedState['userName'], 'panel-admin');
      expect(verifiedState['mfaEnabled'], isTrue);
      expect(verifiedState['mfaInterval'], 60);
      expect(verifiedState['canRegisterPasskey'], isTrue);
      expect(
        verifiedState['passkeys'],
        equals(<Map<String, Object?>>[
          <String, Object?>{
            'id': 'pk-mfa-1',
            'name': 'Work Security Key',
            'createdAt': '2026-12-01 09:00:00',
            'lastUsedAt': '2026-12-20 10:30:00',
          },
        ]),
      );
    });

    test('refreshes captcha before rethrowing ErrAuth on password login', () async {
      var attempt = 0;
      configureClient = (client) {
        client.captchaResponses = <CaptchaData?>[
          const CaptchaData(
            captchaId: 'cap-refreshed',
            base64: 'data:image/png;base64,REFRESHED',
          ),
        ];
        client.onLogin = ({
          required String username,
          required String password,
          required String language,
          String? captcha,
          String? captchaId,
          String? entranceCode,
        }) async {
          attempt++;
          if (attempt == 1) {
            throw const PanelSessionException(
              '面板用户名或密码错误',
              code: 401,
              serverKey: 'ErrAuth',
            );
          }
          return PanelSessionLoginResult(
            authenticated: true,
            mfaRequired: false,
            username: username,
          );
        };
      };

      await expectLater(
        NativePasskeyHandlers.dispatch(
          'signInNativePanelPassword',
          <String, Object?>{
            'username': 'admin',
            'password': 'WRONG_PASSWORD',
          },
        ),
        throwsA(
          isA<PanelSessionException>()
              .having((e) => e.serverKey, 'serverKey', 'ErrAuth'),
        ),
      );

      final client = createdClients.single;
      expect(client.fetchCaptchaCalls, 1);

      // 再次登录省略 captchaId 时应自动沿用 ErrAuth 后刷新的验证码编号。
      final retryState = await NativePasskeyHandlers.dispatch(
        'signInNativePanelPassword',
        <String, Object?>{
          'username': 'admin',
          'password': 'TEST_PASSWORD',
          'captcha': '9876',
        },
      );
      expect(retryState['sessionActive'], isTrue);
      expect(client.lastLoginArgs?['captcha'], '9876');
      expect(client.lastLoginArgs?['captchaId'], 'cap-refreshed');
    });
  });

  group('signInNativeWithPasskey', () {
    test('executes begin -> authenticate -> finish and returns hydrated passkeys', () async {
      final credentialPayload = <String, dynamic>{
        'id': 'cred-signin-1',
        'rawId': 'Y3JlZC1zaWduaW4tMQ',
        'type': 'public-key',
        'response': <String, dynamic>{
          'clientDataJSON': 'Y2xpZW50',
          'authenticatorData': 'YXV0aA',
          'signature': 'c2ln',
        },
      };
      passkeyService.authCredentialResult = credentialPayload;
      configureClient = (client) {
        client.currentUser = const PanelCurrentUserInfo(
          name: 'passkey-user',
          mfaEnabled: true,
          mfaInterval: 30,
        );
        client.passkeys = const <PasskeyInfo>[
          PasskeyInfo(
            id: 'cred-signin-1',
            name: 'Studio Display Key',
            createdAt: '2026-12-10 08:00:00',
            lastUsedAt: '2026-12-24 10:00:00',
          ),
        ];
      };

      final state = await NativePasskeyHandlers.dispatch(
        'signInNativeWithPasskey',
        null,
      );

      final client = createdClients.single;
      expect(
        eventLog.take(3).toList(),
        equals(<String>[
          'beginPasskeyLogin',
          'authenticateCredential',
          'finishPasskeyLogin',
        ]),
      );
      expect(
        passkeyService.lastAuthenticatePublicKey,
        equals(<String, dynamic>{
          'challenge': 'Y2hhbGxlbmdlLWxvZ2lu',
          'rpId': 'panel.example.test',
          'allowCredentials': <dynamic>[],
        }),
      );
      expect(client.lastFinishPasskeyLoginSessionId, 'pk-login-session');
      expect(client.lastFinishPasskeyLoginCredential, equals(credentialPayload));
      expect(state['sessionActive'], isTrue);
      expect(state['userName'], 'passkey-user');
      expect(state['canRegisterPasskey'], isTrue);
      expect(
        state['passkeys'],
        equals(<Map<String, Object?>>[
          <String, Object?>{
            'id': 'cred-signin-1',
            'name': 'Studio Display Key',
            'createdAt': '2026-12-10 08:00:00',
            'lastUsedAt': '2026-12-24 10:00:00',
          },
        ]),
      );
    });

    test('wraps credential error via PasskeyService.toUserMessage', () async {
      final cancelledError = PasskeyAuthCancelledException('user cancelled');
      passkeyService.authError = cancelledError;

      await expectLater(
        NativePasskeyHandlers.dispatch('signInNativeWithPasskey', null),
        throwsA(
          isA<PanelSessionException>()
              .having(
                (e) => e.serverKey,
                'serverKey',
                'ErrPasskeyAuthenticate',
              )
              .having(
                (e) => e.message,
                'message',
                passkeyService.toUserMessage(cancelledError),
              ),
        ),
      );
      expect(createdClients.single.lastFinishPasskeyLoginSessionId, isNull);
    });
  });

  group('registerNativePasskey', () {
    test('normalizes publicKey, registers credential, finishes, and refreshes passkeys', () async {
      final registeredCredential = <String, dynamic>{
        'id': 'pk-new-1',
        'rawId': 'cGstbmV3LTE',
        'type': 'public-key',
        'response': <String, dynamic>{
          'clientDataJSON': 'Y2xpZW50',
          'attestationObject': 'YXR0ZXN0',
        },
      };
      passkeyService.registerCredentialResult = registeredCredential;
      configureClient = (client) {
        client.onFinishPasskeyRegister = ({
          required String sessionId,
          required Map<String, dynamic> credential,
        }) async {
          client.passkeys = const <PasskeyInfo>[
            PasskeyInfo(
              id: 'pk-new-1',
              name: 'Office Key',
              createdAt: '2026-12-24 11:00:00',
              lastUsedAt: '',
            ),
          ];
        };
      };

      await NativePasskeyHandlers.dispatch(
        'signInNativePanelPassword',
        <String, Object?>{
          'username': 'admin',
          'password': 'TEST_PASSWORD',
        },
      );
      eventLog.clear();

      final state = await NativePasskeyHandlers.dispatch(
        'registerNativePasskey',
        <String, Object?>{'name': '  Office Key  '},
      );

      final client = createdClients.single;
      expect(client.lastRegisterPasskeyName, 'Office Key');
      expect(
        eventLog,
        equals(<String>[
          'beginPasskeyRegister',
          'registerCredential',
          'finishPasskeyRegister',
          'listPasskeys',
        ]),
      );

      final normalized = passkeyService.lastRegisterPublicKey!;
      expect((normalized['rp'] as Map)['id'], 'panel.example.test');
      expect((normalized['rp'] as Map)['name'], 'panel.example.test');
      expect((normalized['user'] as Map)['name'], 'admin');
      expect((normalized['user'] as Map)['displayName'], 'admin');
      final selection = normalized['authenticatorSelection'] as Map;
      expect(selection['requireResidentKey'], isFalse);
      expect(selection['residentKey'], 'preferred');
      expect(selection['userVerification'], 'required');
      final excluded = normalized['excludeCredentials'] as List;
      expect(excluded, hasLength(1));
      expect((excluded.first as Map)['transports'], isEmpty);

      expect(client.lastFinishPasskeyRegisterSessionId, 'pk-register-session');
      expect(
        client.lastFinishPasskeyRegisterCredential,
        equals(registeredCredential),
      );
      expect(
        state['passkeys'],
        equals(<Map<String, Object?>>[
          <String, Object?>{
            'id': 'pk-new-1',
            'name': 'Office Key',
            'createdAt': '2026-12-24 11:00:00',
            'lastUsedAt': '',
          },
        ]),
      );
    });

    test('rejects empty name with ArgumentError', () async {
      await expectLater(
        NativePasskeyHandlers.dispatch(
          'registerNativePasskey',
          <String, Object?>{'name': '   '},
        ),
        throwsA(isA<ArgumentError>()),
      );
      await expectLater(
        NativePasskeyHandlers.dispatch('registerNativePasskey', null),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('rejects inactive session with StateError', () async {
      await expectLater(
        NativePasskeyHandlers.dispatch(
          'registerNativePasskey',
          <String, Object?>{'name': 'Office Key'},
        ),
        throwsA(isA<StateError>()),
      );
    });
  });

  group('delete, captcha refresh, and sign out', () {
    test('deleteNativePasskey deletes by id and refreshes passkeys', () async {
      configureClient = (client) {
        client.passkeys = const <PasskeyInfo>[
          PasskeyInfo(
            id: 'pk-1',
            name: 'First Key',
            createdAt: '2026-12-01 08:00:00',
            lastUsedAt: '2026-12-05 08:00:00',
          ),
          PasskeyInfo(
            id: 'pk-2',
            name: 'Second Key',
            createdAt: '2026-12-02 08:00:00',
            lastUsedAt: '2026-12-06 08:00:00',
          ),
        ];
        client.onDeletePasskey = (id) async {
          client.passkeys = client.passkeys
              .where((item) => item.id != id)
              .toList(growable: false);
        };
      };

      await NativePasskeyHandlers.dispatch(
        'signInNativePanelPassword',
        <String, Object?>{
          'username': 'admin',
          'password': 'TEST_PASSWORD',
        },
      );

      final state = await NativePasskeyHandlers.dispatch(
        'deleteNativePasskey',
        <String, Object?>{'id': 'pk-1'},
      );

      final client = createdClients.single;
      expect(client.deletedPasskeyIds, equals(<String>['pk-1']));
      expect(
        state['passkeys'],
        equals(<Map<String, Object?>>[
          <String, Object?>{
            'id': 'pk-2',
            'name': 'Second Key',
            'createdAt': '2026-12-02 08:00:00',
            'lastUsedAt': '2026-12-06 08:00:00',
          },
        ]),
      );

      // 删除确认后若紧随其后的列表刷新失败，缓存中已删除项也应立即移除且暴露 passkeyLoadError。
      client.onDeletePasskey = (id) async {
        client.listPasskeysError = const PanelSessionException(
          'refresh timeout',
          code: 500,
        );
      };
      final afterPartialRefresh = await NativePasskeyHandlers.dispatch(
        'deleteNativePasskey',
        <String, Object?>{'id': 'pk-2'},
      );
      expect(afterPartialRefresh['sessionActive'], isTrue);
      expect(afterPartialRefresh['passkeys'], isEmpty);
      expect(afterPartialRefresh['passkeyLoadError'], 'refresh timeout');
    });

    test('refreshNativePanelCaptcha fetches and exposes new captcha', () async {
      configureClient = (client) {
        client.captchaResponses = <CaptchaData?>[
          const CaptchaData(
            captchaId: 'cap-fresh-1',
            imagePath: '/captcha/fresh.png',
          ),
          const CaptchaData(
            captchaId: 'cap-fresh-2',
            base64: 'data:image/png;base64,FRESH_2',
          ),
        ];
      };

      final first = await NativePasskeyHandlers.dispatch(
        'refreshNativePanelCaptcha',
        null,
      );
      expect(first['needsCaptcha'], isTrue);
      expect(first['captchaId'], 'cap-fresh-1');
      expect(first['captchaImage'], '/captcha/fresh.png');

      final second = await NativePasskeyHandlers.dispatch(
        'refreshNativePanelCaptcha',
        null,
      );
      expect(second['needsCaptcha'], isTrue);
      expect(second['captchaId'], 'cap-fresh-2');
      expect(second['captchaImage'], 'data:image/png;base64,FRESH_2');
      expect(createdClients.single.fetchCaptchaCalls, 2);
    });

    test('signOutNativePanelSession calls logout and clears sessionActive and passkeys', () async {
      configureClient = (client) {
        client.currentUser = const PanelCurrentUserInfo(
          name: 'admin',
          mfaEnabled: true,
          mfaInterval: 30,
        );
        client.passkeys = const <PasskeyInfo>[
          PasskeyInfo(
            id: 'pk-1',
            name: 'Primary Key',
            createdAt: '2026-12-01 08:00:00',
            lastUsedAt: '2026-12-02 08:00:00',
          ),
        ];
      };

      final signedIn = await NativePasskeyHandlers.dispatch(
        'signInNativePanelPassword',
        <String, Object?>{
          'username': 'admin',
          'password': 'TEST_PASSWORD',
        },
      );
      expect(signedIn['sessionActive'], isTrue);
      expect(signedIn['passkeys'], hasLength(1));

      final signedOut = await NativePasskeyHandlers.dispatch(
        'signOutNativePanelSession',
        null,
      );

      expect(createdClients.single.logoutCalls, 1);
      expect(signedOut['sessionActive'], isFalse);
      expect(signedOut['mfaRequired'], isFalse);
      expect(signedOut['mfaPendingSessionId'], '');
      expect(signedOut['userName'], '');
      expect(signedOut['mfaEnabled'], isFalse);
      expect(signedOut['canRegisterPasskey'], isFalse);
      expect(signedOut['passkeys'], isEmpty);
    });
  });
}
