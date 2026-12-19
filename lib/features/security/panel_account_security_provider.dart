import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:onepanel_client/core/config/api_config.dart';
import 'package:onepanel_client/core/network/browser_connection_policy.dart';
import 'package:onepanel_client/core/network/panel_session_client.dart';
import 'package:onepanel_client/core/presentation/safe_change_notifier.dart';
import 'package:onepanel_client/core/services/logger/logger_service.dart';
import 'package:onepanel_client/core/services/passkey_service.dart';
import 'package:onepanel_client/core/utils/error_message_utils.dart';
import 'package:onepanel_client/data/models/auth_models.dart';
import 'package:onepanel_client/data/models/setting_models.dart' show PasskeyInfo;

part 'panel_account_security_provider_login_part.dart';
part 'panel_account_security_provider_operations_part.dart';
part 'panel_account_security_provider_session_part.dart';

typedef PanelSessionClientFactory = PanelSessionClient Function(ApiConfig server);

class PanelAccountSecurityProvider extends ChangeNotifier
    with SafeChangeNotifier {
  PanelAccountSecurityProvider({
    required this.server,
    PanelSessionClientFactory? clientFactory,
    PasskeyService? passkeyService,
    bool isBrowserRuntime = kIsWeb,
  })  : _isBrowserRuntime = isBrowserRuntime,
        _clientFactory = clientFactory,
        _passkeyService = passkeyService ?? PasskeyService() {
    _tryCreateSessionClient();
  }

  static PanelSessionClient _defaultClientFactory(
    ApiConfig server, {
    bool isBrowserRuntime = kIsWeb,
  }) =>
      PanelSessionClient(
        baseUrl: server.url,
        allowInsecureTls: server.allowInsecureTls,
        isBrowserRuntime: isBrowserRuntime,
      );

  final ApiConfig server;
  final bool _isBrowserRuntime;
  final PanelSessionClientFactory? _clientFactory;
  PanelSessionClient? _sessionClient;
  final PasskeyService _passkeyService;

  String? _initError;
  String? _initErrorKey;

  bool _sessionActive = false;
  bool _isAuthenticating = false;
  bool _isBusy = false;
  bool _needsCaptcha = false;
  bool _passkeySetting = false;
  String? _panelLanguage;
  CaptchaData? _captcha;
  String? _mfaPendingSessionId;
  String? _loginError;
  String? _loginErrorKey;
  String? _actionError;
  String? _actionErrorKey;
  String? _refreshError;
  String? _refreshErrorKey;
  String? _passkeyLoadError;
  String? _passkeyLoadErrorKey;
  bool _untrustedTransportConfirmed = false;

  PanelCurrentUserInfo? _currentUser;
  PanelMfaSetupInfo? _mfaSetup;
  List<PasskeyInfo> _passkeys = const <PasskeyInfo>[];
  bool _passkeysSupported = true;
  PasskeyAvailabilityResult _passkeyAvailability =
      const PasskeyAvailabilityResult.unsupported('');
  bool _passkeyAvailabilityLoaded = false;
  int _sessionEpoch = 0;
  int _mfaSetupEpoch = 0;
  Future<void>? _pendingAuthFuture;
  Future<bool>? _pendingSignOutFuture;
  int _activeSessionOpCount = 0;
  Completer<void>? _opsIdleCompleter;

  bool get isOnePanel => server.panelType == ApiConfig.onePanelType;
  bool get hasInitError => _initError != null;
  String? get initError => _initError;
  String? get initErrorKey => _initErrorKey;
  bool get isSessionLoginSupported =>
      isOnePanel && !_isBrowserRuntime && _sessionClient != null;
  bool get isHttpsConnection =>
      Uri.tryParse(server.url)?.scheme.toLowerCase() == 'https';
  bool get isTrustedHttps => isHttpsConnection && !server.allowInsecureTls;
  bool get isUntrustedTransportConfirmed =>
      isTrustedHttps || _untrustedTransportConfirmed;
  bool get sessionActive => _sessionActive;
  bool get isAuthenticating => _isAuthenticating;
  bool get isBusy => _isBusy;
  bool get needsCaptcha => _needsCaptcha;
  bool get passkeySetting => _passkeySetting;

  /// 当前服务器与设备是否都支持通行密钥登录。
  bool get passkeyLoginAvailable =>
      _passkeySetting &&
      _passkeyAvailability.isSupported &&
      _passkeyService.hasRelyingPartyAssociation(server.url);
  String? get panelLanguage => _panelLanguage;
  CaptchaData? get captcha => _captcha;
  String? get mfaPendingSessionId => _mfaPendingSessionId;
  bool get isAwaitingMfaStep => _mfaPendingSessionId != null;
  String? get loginError => _loginError;
  String? get loginErrorKey => _loginErrorKey;
  String? get actionError => _actionError;
  String? get actionErrorKey => _actionErrorKey;
  String? get refreshError => _refreshError;
  String? get refreshErrorKey => _refreshErrorKey;
  String? get passkeyLoadError => _passkeyLoadError;
  String? get passkeyLoadErrorKey => _passkeyLoadErrorKey;

  PanelCurrentUserInfo? get currentUser => _currentUser;
  bool get mfaEnabled => _currentUser?.mfaEnabled ?? false;
  String get defaultMfaTitle {
    final trimmed = server.name.trim();
    return trimmed.isEmpty ? '1Panel' : trimmed;
  }

  int get defaultMfaInterval {
    final interval = _currentUser?.mfaInterval ?? 30;
    return interval >= 15 && interval <= 60 ? interval : 30;
  }

  PanelMfaSetupInfo? get mfaSetup => _mfaSetup;
  List<PasskeyInfo> get passkeys => _passkeys;
  bool get passkeysSupported => _passkeysSupported;
  PasskeyAvailabilityResult get passkeyAvailability => _passkeyAvailability;
  bool get passkeyAvailabilityLoaded => _passkeyAvailabilityLoaded;

  bool get canRegisterPasskey =>
      _sessionActive &&
      _passkeysSupported &&
      _passkeyLoadError == null &&
      isHttpsConnection &&
      _passkeyAvailability.isSupported &&
      _passkeyService.hasRelyingPartyAssociation(server.url) &&
      !_isBusy;

  void confirmUntrustedTransport() {
    if (_untrustedTransportConfirmed) return;
    _untrustedTransportConfirmed = true;
    notifyListeners();
  }

  void _tryCreateSessionClient() {
    _sessionClient = null;
    _initError = null;
    _initErrorKey = null;
    _actionError = null;
    _actionErrorKey = null;
    try {
      final factory = _clientFactory;
      if (factory != null) {
        _sessionClient = factory(server);
        return;
      }
      if (BrowserConnectionPolicy.issue(server.url) != null) {
        throw ArgumentError.value(server.url, 'baseUrl', 'Invalid panel URL');
      }
      _sessionClient = _defaultClientFactory(
        server,
        isBrowserRuntime: _isBrowserRuntime,
      );
    } catch (error, stackTrace) {
      appLogger.wWithPackage(
        'features.security.panel_account_security',
        'failed to initialize session client',
        error: error,
        stackTrace: stackTrace,
      );
      _initError = ErrorMessageUtils.userFacingMessage(error);
      _initErrorKey = error is ArgumentError ? 'ErrSessionInvalidUrl' : null;
      _actionError = _initError;
      _actionErrorKey = _initErrorKey;
    }
  }

  Future<void> initialize() async {
    if (!isSessionLoginSupported) return;
    _passkeyAvailability =
        await _passkeyService.getAvailabilityForServer(server.url);
    _passkeyAvailabilityLoaded = true;
    notifyListeners();
  }

  Future<void> retryInitialize() async {
    if (isDisposed) return;
    _tryCreateSessionClient();
    notifyListeners();
    if (isSessionLoginSupported) {
      await initialize();
    }
  }

  Future<void> _cleanupOnDispose(
    Future<void>? pendingAuth,
    Future<void>? pendingOps,
  ) async {
    try {
      await pendingAuth;
    } catch (error) {
      // 销毁时忽略在途认证错误，确保随后的服务端注销执行。
      appLogger.dWithPackage(
        'features.security.panel_account_security',
        '销毁时忽略在途认证错误: $error',
      );
    }
    try {
      await pendingOps;
    } catch (error) {
      appLogger.dWithPackage(
        'features.security.panel_account_security',
        '销毁时忽略在途操作错误: $error',
      );
    }
    final client = _sessionClient;
    if (client == null) return;
    try {
      await client.logout();
    } finally {
      client.close();
    }
  }

  @override
  void dispose() {
    _sessionEpoch++;
    final pendingAuth = _pendingAuthFuture;
    final pendingOps =
        _activeSessionOpCount > 0 ? _opsIdleCompleter?.future : null;
    super.dispose();
    unawaited(_cleanupOnDispose(pendingAuth, pendingOps));
  }
}
