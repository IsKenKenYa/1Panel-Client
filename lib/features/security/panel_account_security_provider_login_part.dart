part of 'panel_account_security_provider.dart';

extension PanelAccountSecurityLogin on PanelAccountSecurityProvider {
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
      final client = _sessionClient;
      if (client == null) return;
      final meta = await client.fetchLoginMeta();
      if (epoch != _sessionEpoch || isDisposed) return;
      _needsCaptcha = meta.needCaptcha;
      _passkeySetting = meta.passkeySetting;
      _panelLanguage = meta.language;
      if (_needsCaptcha) {
        final captchaData = await client.fetchCaptcha();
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
    final client = _sessionClient;
    if (client == null) return;
    try {
      final fetched = await client.fetchCaptcha();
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
      final client = _sessionClient;
      if (client == null) return false;
      final effectiveLanguage =
          (_panelLanguage != null && _panelLanguage!.isNotEmpty)
              ? _panelLanguage!
              : language;
      final result = await client.login(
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
      final client = _sessionClient;
      if (client == null) return false;
      final begin = await client.beginPasskeyLogin();
      if (epoch != _sessionEpoch || isDisposed) return false;
      final credential = await _passkeyService.authenticateCredential(
        Map<String, dynamic>.from(begin.publicKey as Map),
      );
      if (epoch != _sessionEpoch || isDisposed) return false;
      final result = await client.finishPasskeyLogin(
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
      final client = _sessionClient;
      if (client == null) return false;
      final result = await client.completeMfaLogin(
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
}
