import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:onepanel_client/core/config/api_config.dart';
import 'package:onepanel_client/core/network/panel_session_client.dart';
import 'package:onepanel_client/core/presentation/safe_change_notifier.dart';
import 'package:onepanel_client/core/services/logger/logger_service.dart';
import 'package:onepanel_client/core/services/passkey_service.dart';
import 'package:onepanel_client/core/utils/error_message_utils.dart';
import 'package:onepanel_client/data/models/auth_models.dart';
import 'package:onepanel_client/data/models/setting_models.dart' show PasskeyInfo;

typedef PanelSessionClientFactory = PanelSessionClient Function(ApiConfig server);

class PanelAccountSecurityProvider extends ChangeNotifier
    with SafeChangeNotifier {
  PanelAccountSecurityProvider({
    required this.server,
    PanelSessionClientFactory? clientFactory,
    PasskeyService? passkeyService,
    bool isBrowserRuntime = kIsWeb,
  })  : _isBrowserRuntime = isBrowserRuntime,
        _sessionClient = clientFactory != null
            ? clientFactory(server)
            : _defaultClientFactory(
                server,
                isBrowserRuntime: isBrowserRuntime,
              ),
        _passkeyService = passkeyService ?? PasskeyService();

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
  final PanelSessionClient _sessionClient;
  final PasskeyService _passkeyService;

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
  bool get isSessionLoginSupported => isOnePanel && !_isBrowserRuntime;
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

  void _enterSessionOp() {
    _activeSessionOpCount++;
    if (_opsIdleCompleter == null || _opsIdleCompleter!.isCompleted) {
      _opsIdleCompleter = Completer<void>();
    }
  }

  void _exitSessionOp() {
    if (_activeSessionOpCount > 0) {
      _activeSessionOpCount--;
    }
    if (_activeSessionOpCount == 0 &&
        _opsIdleCompleter != null &&
        !_opsIdleCompleter!.isCompleted) {
      _opsIdleCompleter!.complete();
    }
  }

  void confirmUntrustedTransport() {
    if (_untrustedTransportConfirmed) return;
    _untrustedTransportConfirmed = true;
    notifyListeners();
  }

  Future<void> initialize() async {
    if (!isSessionLoginSupported) return;
    _passkeyAvailability =
        await _passkeyService.getAvailabilityForServer(server.url);
    _passkeyAvailabilityLoaded = true;
    notifyListeners();
  }

  Future<void> prepareLogin() async {
    if (!isSessionLoginSupported) {
      _loginError = 'Web 端受浏览器 Cookie 安全限制不支持应用内会话登录，请使用下方网页入口';
      _loginErrorKey = 'ErrSessionBrowserUnsupported';
      notifyListeners();
      return;
    }
    if (_pendingSignOutFuture != null) {
      await _pendingSignOutFuture;
    }
    if (isDisposed) return;
    _loginError = null;
    _loginErrorKey = null;
    _mfaPendingSessionId = null;
    final epoch = _sessionEpoch;
    notifyListeners();
    try {
      final meta = await _sessionClient.fetchLoginMeta();
      if (epoch != _sessionEpoch || isDisposed) return;
      _needsCaptcha = meta.needCaptcha;
      _passkeySetting = meta.passkeySetting;
      _panelLanguage = meta.language;
      if (_needsCaptcha) {
        final captchaData = await _sessionClient.fetchCaptcha();
        if (epoch != _sessionEpoch || isDisposed) return;
        _captcha = captchaData;
      } else {
        _captcha = null;
      }
    } catch (error, stackTrace) {
      if (epoch != _sessionEpoch || isDisposed) return;
      appLogger.wWithPackage(
        'features.security.panel_account_security',
        'prepareLogin failed: $error',
        error: error,
        stackTrace: stackTrace,
      );
      _setLoginError(error);
    }
    if (epoch == _sessionEpoch && !isDisposed) {
      notifyListeners();
    }
  }

  Future<void> refreshCaptcha({bool preserveLoginError = false}) async {
    if (!isSessionLoginSupported) return;
    final epoch = _sessionEpoch;
    try {
      final fetched = await _sessionClient.fetchCaptcha();
      if (epoch != _sessionEpoch || isDisposed) return;
      _captcha = fetched;
      _needsCaptcha = true;
      if (!preserveLoginError) {
        _loginError = null;
        _loginErrorKey = null;
      }
    } catch (error) {
      if (epoch != _sessionEpoch || isDisposed) return;
      if (!preserveLoginError) {
        _setLoginError(error);
      }
    }
    if (epoch == _sessionEpoch && !isDisposed) {
      notifyListeners();
    }
  }

  Future<bool> signInWithPassword({
    required String username,
    required String password,
    required String language,
    String? captchaCode,
    String? entranceCode,
  }) async {
    if (!isSessionLoginSupported) {
      _loginError = 'Web 端受浏览器 Cookie 安全限制不支持应用内会话登录，请使用下方网页入口';
      _loginErrorKey = 'ErrSessionBrowserUnsupported';
      notifyListeners();
      return false;
    }
    if (!isUntrustedTransportConfirmed) {
      _loginError = '当前连接非受信任 HTTPS，请先确认传输风险后再登录';
      _loginErrorKey = 'ErrSessionUntrustedTransport';
      notifyListeners();
      return false;
    }
    if (_pendingSignOutFuture != null) {
      await _pendingSignOutFuture;
    }
    if (isDisposed || !isUntrustedTransportConfirmed) return false;
    _isAuthenticating = true;
    _loginError = null;
    _loginErrorKey = null;
    final epoch = _sessionEpoch;
    notifyListeners();
    final future = _runSignInWithPassword(
      epoch: epoch,
      username: username,
      password: password,
      language: language,
      captchaCode: captchaCode,
      entranceCode: entranceCode,
    );
    _pendingAuthFuture = future;
    return future;
  }

  Future<bool> _runSignInWithPassword({
    required int epoch,
    required String username,
    required String password,
    required String language,
    String? captchaCode,
    String? entranceCode,
  }) async {
    try {
      final effectiveLanguage =
          (_panelLanguage != null && _panelLanguage!.isNotEmpty)
              ? _panelLanguage!
              : language;
      final result = await _sessionClient.login(
        username: username,
        password: password,
        language: effectiveLanguage,
        captcha: captchaCode,
        captchaId: _captcha?.captchaId,
        entranceCode: entranceCode,
      );
      if (epoch != _sessionEpoch || isDisposed) {
        return false;
      }
      if (result.mfaRequired && result.mfaSession != null) {
        _mfaPendingSessionId = result.mfaSession;
        return false;
      }
      if (result.authenticated) {
        return await _hydrateAuthenticatedSession(epoch);
      }
      _loginError = '登录失败';
      _loginErrorKey = 'ErrSessionLoginFailed';
      return false;
    } catch (error, stackTrace) {
      if (epoch != _sessionEpoch || isDisposed) {
        return false;
      }
      appLogger.wWithPackage(
        'features.security.panel_account_security',
        'session login failed',
        error: error,
        stackTrace: stackTrace,
      );
      _setLoginError(error);
      if (error is PanelSessionException &&
          (error.serverKey == 'ErrAuth' ||
              error.serverKey == 'ErrCaptchaCode')) {
        await refreshCaptcha(preserveLoginError: true);
      }
      return false;
    } finally {
      _pendingAuthFuture = null;
      if (epoch == _sessionEpoch && !isDisposed) {
        _isAuthenticating = false;
        notifyListeners();
      }
    }
  }

  /// 用通行密钥登录面板会话。
  Future<bool> signInWithPasskey() async {
    if (!isSessionLoginSupported || !passkeyLoginAvailable) return false;
    if (_pendingSignOutFuture != null) {
      await _pendingSignOutFuture;
    }
    if (isDisposed || !isUntrustedTransportConfirmed) return false;
    _isAuthenticating = true;
    _loginError = null;
    _loginErrorKey = null;
    final epoch = _sessionEpoch;
    notifyListeners();
    try {
      final begin = await _sessionClient.beginPasskeyLogin();
      if (epoch != _sessionEpoch || isDisposed) return false;
      final credential = await _passkeyService.authenticateCredential(
        Map<String, dynamic>.from(begin.publicKey as Map),
      );
      if (epoch != _sessionEpoch || isDisposed) return false;
      final result = await _sessionClient.finishPasskeyLogin(
        sessionId: begin.sessionId!,
        credential: credential,
      );
      if (epoch != _sessionEpoch || isDisposed) return false;
      if (result.authenticated) {
        return await _hydrateAuthenticatedSession(epoch);
      }
      _loginError = '登录失败';
      _loginErrorKey = 'ErrSessionLoginFailed';
      return false;
    } catch (error, stackTrace) {
      if (epoch != _sessionEpoch || isDisposed) return false;
      appLogger.wWithPackage(
        'features.security.panel_account_security',
        'passkey login failed',
        error: error,
        stackTrace: stackTrace,
      );
      _setLoginError(error);
      return false;
    } finally {
      if (epoch == _sessionEpoch && !isDisposed) {
        _isAuthenticating = false;
        notifyListeners();
      }
    }
  }

  Future<bool> submitMfaLogin(String code, {String? entranceCode}) async {
    if (!isSessionLoginSupported) return false;
    if (_pendingSignOutFuture != null) {
      await _pendingSignOutFuture;
    }
    if (isDisposed) return false;
    final sessionId = _mfaPendingSessionId;
    if (sessionId == null || sessionId.isEmpty) {
      _loginError = '缺少 MFA 会话，请重新登录';
      _loginErrorKey = 'ErrSessionMfaMissing';
      notifyListeners();
      return false;
    }
    _isAuthenticating = true;
    _loginError = null;
    _loginErrorKey = null;
    final epoch = _sessionEpoch;
    notifyListeners();
    final future = _runSubmitMfaLogin(
      epoch: epoch,
      sessionId: sessionId,
      code: code,
      entranceCode: entranceCode,
    );
    _pendingAuthFuture = future;
    return future;
  }

  Future<bool> _runSubmitMfaLogin({
    required int epoch,
    required String sessionId,
    required String code,
    String? entranceCode,
  }) async {
    try {
      final result = await _sessionClient.completeMfaLogin(
        sessionId: sessionId,
        code: code,
        entranceCode: entranceCode,
      );
      if (epoch != _sessionEpoch || isDisposed) {
        return false;
      }
      if (result.authenticated) {
        _mfaPendingSessionId = null;
        return await _hydrateAuthenticatedSession(epoch);
      }
      _loginError = 'MFA 验证失败';
      _loginErrorKey = 'ErrSessionMfaVerifyFailed';
      return false;
    } catch (error) {
      if (epoch != _sessionEpoch || isDisposed) {
        return false;
      }
      _setLoginError(error);
      if (error is PanelSessionException &&
          error.serverKey == 'ErrCaptchaCode') {
        _mfaPendingSessionId = null;
        await refreshCaptcha(preserveLoginError: true);
      }
      return false;
    } finally {
      _pendingAuthFuture = null;
      if (epoch == _sessionEpoch && !isDisposed) {
        _isAuthenticating = false;
        notifyListeners();
      }
    }
  }

  void cancelMfaStep() {
    _mfaPendingSessionId = null;
    _loginError = null;
    _loginErrorKey = null;
    notifyListeners();
  }

  void _setLoginError(Object error) {
    if (error is PanelSessionException) {
      _loginError = error.message;
      _loginErrorKey = error.serverKey;
      return;
    }
    _loginError = ErrorMessageUtils.userFacingMessage(error);
    _loginErrorKey = null;
  }

  Future<bool> _hydrateAuthenticatedSession(int epoch) async {
    try {
      final user = await _sessionClient.getCurrentUser();
      if (epoch != _sessionEpoch || isDisposed) {
        return false;
      }
      final passkeyState = await _loadPasskeysSafely();
      if (epoch != _sessionEpoch || isDisposed) {
        return false;
      }
      _currentUser = user;
      _passkeys = passkeyState.items;
      _passkeysSupported = passkeyState.supported;
      _passkeyLoadError = passkeyState.error;
      _passkeyLoadErrorKey = passkeyState.errorKey;
      _sessionActive = true;
      _mfaPendingSessionId = null;
      _mfaSetup = null;
      _actionError = null;
      _actionErrorKey = null;
      _refreshError = null;
      _refreshErrorKey = null;
      return true;
    } catch (_) {
      if (epoch == _sessionEpoch && !isDisposed) {
        await _sessionClient.logout();
      }
      rethrow;
    }
  }

  Future<
      ({
        List<PasskeyInfo> items,
        bool supported,
        String? error,
        String? errorKey,
      })> _loadPasskeysSafely() async {
    try {
      final list = await _sessionClient.listPasskeys();
      return (items: list, supported: true, error: null, errorKey: null);
    } on PanelSessionException catch (error) {
      if (error.code == 401) rethrow;
      if (error.code == 404 || error.code == 405 || error.code == 501) {
        return (
          items: const <PasskeyInfo>[],
          supported: false,
          error: null,
          errorKey: null,
        );
      }
      return (
        items: const <PasskeyInfo>[],
        supported: true,
        error: error.message,
        errorKey: error.serverKey,
      );
    } catch (error) {
      return (
        items: const <PasskeyInfo>[],
        supported: true,
        error: ErrorMessageUtils.userFacingMessage(error),
        errorKey: null,
      );
    }
  }

  Future<void> refreshSessionData() async {
    if (!_sessionActive || _isBusy) return;
    final epoch = _sessionEpoch;
    _isBusy = true;
    _actionError = null;
    _actionErrorKey = null;
    _refreshError = null;
    _refreshErrorKey = null;
    _enterSessionOp();
    notifyListeners();
    try {
      final user = await _sessionClient.getCurrentUser();
      if (epoch != _sessionEpoch || isDisposed) return;
      _currentUser = user;
      final passkeyState = await _loadPasskeysSafely();
      if (epoch != _sessionEpoch || isDisposed) return;
      _passkeysSupported = passkeyState.supported;
      if (passkeyState.error == null) {
        _passkeys = passkeyState.items;
        _passkeyLoadError = null;
        _passkeyLoadErrorKey = null;
      } else if (_passkeys.isNotEmpty) {
        _refreshError = passkeyState.error;
        _refreshErrorKey = passkeyState.errorKey;
      } else {
        _passkeyLoadError = passkeyState.error;
        _passkeyLoadErrorKey = passkeyState.errorKey;
      }
    } catch (error) {
      if (epoch != _sessionEpoch || isDisposed) return;
      _handleSessionError(error, isRefresh: true);
    } finally {
      _exitSessionOp();
      if (epoch == _sessionEpoch && !isDisposed) {
        _isBusy = false;
        notifyListeners();
      }
    }
  }

  Future<void> retryPasskeys() async {
    if (!_sessionActive || _isBusy) return;
    final epoch = _sessionEpoch;
    _isBusy = true;
    _actionError = null;
    _actionErrorKey = null;
    _enterSessionOp();
    notifyListeners();
    try {
      final passkeyState = await _loadPasskeysSafely();
      if (epoch != _sessionEpoch || isDisposed) return;
      _passkeysSupported = passkeyState.supported;
      if (passkeyState.error == null) {
        _passkeys = passkeyState.items;
        _passkeyLoadError = null;
        _passkeyLoadErrorKey = null;
      } else if (_passkeys.isNotEmpty) {
        _refreshError = passkeyState.error;
        _refreshErrorKey = passkeyState.errorKey;
      } else {
        _passkeyLoadError = passkeyState.error;
        _passkeyLoadErrorKey = passkeyState.errorKey;
      }
    } catch (error) {
      if (epoch != _sessionEpoch || isDisposed) return;
      _handleSessionError(error);
    } finally {
      _exitSessionOp();
      if (epoch == _sessionEpoch && !isDisposed) {
        _isBusy = false;
        notifyListeners();
      }
    }
  }

  Future<void> _refreshCurrentUser(int epoch) async {
    final user = await _sessionClient.getCurrentUser();
    if (epoch != _sessionEpoch || isDisposed) return;
    _currentUser = user;
  }

  Future<void> _refreshPasskeys(int epoch) async {
    final items = await _sessionClient.listPasskeys();
    if (epoch != _sessionEpoch || isDisposed) return;
    _passkeys = items;
    _passkeyLoadError = null;
    _passkeyLoadErrorKey = null;
  }

  Future<bool> _refreshCurrentUserAfterMutation(int epoch) async {
    try {
      await _refreshCurrentUser(epoch);
      return true;
    } catch (error) {
      if (epoch != _sessionEpoch || isDisposed) return false;
      if (error is PanelSessionException && error.code == 401) {
        _handleSessionError(error);
        return false;
      }
      _handleSessionError(error, isRefresh: true);
      return true;
    }
  }

  Future<bool> _refreshPasskeysAfterMutation(int epoch) async {
    try {
      await _refreshPasskeys(epoch);
      return true;
    } catch (error) {
      if (epoch != _sessionEpoch || isDisposed) return false;
      if (error is PanelSessionException && error.code == 401) {
        _handleSessionError(error);
        return false;
      }
      _handleSessionError(error, isRefresh: true);
      return true;
    }
  }

  void clearMfaSetup() {
    _mfaSetupEpoch++;
    if (_mfaSetup == null) return;
    _mfaSetup = null;
    notifyListeners();
  }

  Future<bool> loadMfaSetup({String? title, int? interval}) async {
    if (!_sessionActive || _isBusy) return false;
    final epoch = _sessionEpoch;
    final mfaEpoch = _mfaSetupEpoch;
    _isBusy = true;
    _actionError = null;
    _actionErrorKey = null;
    _enterSessionOp();
    notifyListeners();
    try {
      final effectiveTitle =
          (title != null && title.trim().isNotEmpty) ? title.trim() : defaultMfaTitle;
      final candidateInterval = interval ?? defaultMfaInterval;
      final effectiveInterval =
          (candidateInterval >= 15 && candidateInterval <= 60)
              ? candidateInterval
              : 30;
      final setup = await _sessionClient.loadMfaSetup(
        title: effectiveTitle,
        interval: effectiveInterval,
      );
      if (epoch != _sessionEpoch || mfaEpoch != _mfaSetupEpoch || isDisposed) {
        return false;
      }
      _mfaSetup = setup;
      return true;
    } catch (error) {
      if (epoch != _sessionEpoch || isDisposed) return false;
      _handleSessionError(error);
      return false;
    } finally {
      _exitSessionOp();
      if (epoch == _sessionEpoch && !isDisposed) {
        _isBusy = false;
        notifyListeners();
      }
    }
  }

  Future<bool> bindMfa(String code) async {
    final setup = _mfaSetup;
    if (!_sessionActive || setup == null || _isBusy) return false;
    final epoch = _sessionEpoch;
    _isBusy = true;
    _actionError = null;
    _actionErrorKey = null;
    _enterSessionOp();
    notifyListeners();
    try {
      await _sessionClient.bindMfa(
        secret: setup.secret,
        code: code.trim(),
        interval: setup.interval,
      );
      if (epoch != _sessionEpoch || isDisposed) return false;
      _mfaSetup = null;
      _currentUser = PanelCurrentUserInfo(
        name: _currentUser?.name ?? '',
        mfaEnabled: true,
        mfaInterval: setup.interval,
      );
      return await _refreshCurrentUserAfterMutation(epoch);
    } catch (error) {
      if (epoch != _sessionEpoch || isDisposed) return false;
      _handleSessionError(error);
      return false;
    } finally {
      _exitSessionOp();
      if (epoch == _sessionEpoch && !isDisposed) {
        _isBusy = false;
        notifyListeners();
      }
    }
  }

  Future<bool> unbindMfa() async {
    if (!_sessionActive || _isBusy) return false;
    final epoch = _sessionEpoch;
    _isBusy = true;
    _actionError = null;
    _actionErrorKey = null;
    _enterSessionOp();
    notifyListeners();
    try {
      await _sessionClient.closeMfa();
      if (epoch != _sessionEpoch || isDisposed) return false;
      _mfaSetup = null;
      _currentUser = PanelCurrentUserInfo(
        name: _currentUser?.name ?? '',
        mfaEnabled: false,
        mfaInterval: _currentUser?.mfaInterval ?? 30,
      );
      return await _refreshCurrentUserAfterMutation(epoch);
    } catch (error) {
      if (epoch != _sessionEpoch || isDisposed) return false;
      _handleSessionError(error);
      return false;
    } finally {
      _exitSessionOp();
      if (epoch == _sessionEpoch && !isDisposed) {
        _isBusy = false;
        notifyListeners();
      }
    }
  }

  Future<bool> registerPasskey(String name) async {
    if (!_sessionActive || _isBusy) return false;
    if (!_passkeyAvailability.isSupported ||
        !_passkeyService.hasRelyingPartyAssociation(server.url)) {
      _actionError = _passkeyAvailability.reason ?? '当前设备暂不支持 Passkey';
      _actionErrorKey = 'ErrPasskeyDisabled';
      notifyListeners();
      return false;
    }
    final epoch = _sessionEpoch;
    _isBusy = true;
    _actionError = null;
    _actionErrorKey = null;
    _enterSessionOp();
    notifyListeners();
    try {
      final begin = await _sessionClient.beginPasskeyRegister(name);
      if (epoch != _sessionEpoch || isDisposed) return false;
      final publicKey = PasskeyService.normalizeRegisterPublicKey(
        Map<String, dynamic>.from(begin.publicKey as Map),
      );
      final credential = await _passkeyService.registerCredential(publicKey);
      if (epoch != _sessionEpoch || isDisposed) return false;
      await _sessionClient.finishPasskeyRegister(
        sessionId: begin.sessionId!,
        credential: credential,
      );
      if (epoch != _sessionEpoch || isDisposed) return false;
      final trimmedName = name.trim();
      final credentialId = credential['id'] as String?;
      if (credentialId != null && credentialId.isNotEmpty) {
        _passkeys = [
          ..._passkeys.where((item) => item.id != credentialId),
          PasskeyInfo(
            id: credentialId,
            name: trimmedName.isEmpty ? 'Passkey' : trimmedName,
          ),
        ];
      }
      return await _refreshPasskeysAfterMutation(epoch);
    } catch (error) {
      if (epoch != _sessionEpoch || isDisposed) return false;
      _handleSessionError(error);
      return false;
    } finally {
      _exitSessionOp();
      if (epoch == _sessionEpoch && !isDisposed) {
        _isBusy = false;
        notifyListeners();
      }
    }
  }

  Future<bool> deletePasskey(String id) async {
    if (!_sessionActive || _isBusy) return false;
    final epoch = _sessionEpoch;
    _isBusy = true;
    _actionError = null;
    _actionErrorKey = null;
    _enterSessionOp();
    notifyListeners();
    try {
      await _sessionClient.deletePasskey(id);
      if (epoch != _sessionEpoch || isDisposed) return false;
      _passkeys = _passkeys
          .where((item) => item.id != id)
          .toList(growable: false);
      return await _refreshPasskeysAfterMutation(epoch);
    } catch (error) {
      if (epoch != _sessionEpoch || isDisposed) return false;
      _handleSessionError(error);
      return false;
    } finally {
      _exitSessionOp();
      if (epoch == _sessionEpoch && !isDisposed) {
        _isBusy = false;
        notifyListeners();
      }
    }
  }

  Future<bool> signOut() {
    final activeSignOut = _pendingSignOutFuture;
    if (activeSignOut != null) {
      return activeSignOut;
    }
    final future = _performSignOut();
    _pendingSignOutFuture = future;
    return future;
  }

  Future<bool> _performSignOut() async {
    _sessionEpoch++;
    final pendingAuth = _pendingAuthFuture;
    final pendingOps =
        _activeSessionOpCount > 0 ? _opsIdleCompleter?.future : null;
    _sessionActive = false;
    _currentUser = null;
    _mfaSetup = null;
    _passkeys = const <PasskeyInfo>[];
    _passkeysSupported = true;
    _passkeyLoadError = null;
    _passkeyLoadErrorKey = null;
    _mfaPendingSessionId = null;
    _untrustedTransportConfirmed = false;
    _actionError = null;
    _actionErrorKey = null;
    _refreshError = null;
    _refreshErrorKey = null;
    _loginError = null;
    _loginErrorKey = null;
    _isAuthenticating = false;
    _isBusy = true;
    notifyListeners();
    var remoteRevoked = true;
    try {
      if (pendingAuth != null) {
        try {
          await pendingAuth;
        } catch (error) {
          appLogger.dWithPackage(
            'features.security.panel_account_security',
            '注销时忽略在途认证错误: $error',
          );
        }
      }
      if (pendingOps != null) {
        try {
          await pendingOps;
        } catch (error) {
          appLogger.dWithPackage(
            'features.security.panel_account_security',
            '注销时忽略在途操作错误: $error',
          );
        }
      }
      remoteRevoked = await _sessionClient.logout();
    } finally {
      _pendingSignOutFuture = null;
      if (!remoteRevoked) {
        _actionError = '已清除本地会话，但未能确认面板端注销，请在面板中核对会话状态';
        _actionErrorKey = 'ErrSessionRemoteLogout';
      }
      _isBusy = false;
      notifyListeners();
    }
    return remoteRevoked;
  }

  void _handleSessionError(Object error, {bool isRefresh = false}) {
    if (error is PanelSessionException && error.code == 401) {
      _sessionActive = false;
      _currentUser = null;
      _mfaSetup = null;
      _passkeys = const <PasskeyInfo>[];
      _passkeyLoadError = null;
      _passkeyLoadErrorKey = null;
      _actionError = error.message;
      _actionErrorKey = error.serverKey;
      _refreshError = null;
      _refreshErrorKey = null;
      return;
    }
    final String message;
    final String? serverKey;
    if (error is PanelSessionException) {
      message = error.message;
      serverKey = error.serverKey;
    } else {
      final passkeyMessage = _passkeyService.toUserMessage(error);
      message = passkeyMessage.isNotEmpty
          ? passkeyMessage
          : ErrorMessageUtils.userFacingMessage(error);
      serverKey = null;
    }
    if (isRefresh && _sessionActive && _currentUser != null) {
      _refreshError = message;
      _refreshErrorKey = serverKey;
    } else {
      _actionError = message;
      _actionErrorKey = serverKey;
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
    try {
      await _sessionClient.logout();
    } finally {
      _sessionClient.close();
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
