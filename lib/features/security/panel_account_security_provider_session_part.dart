part of 'panel_account_security_provider.dart';

extension PanelAccountSecuritySession on PanelAccountSecurityProvider {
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

  Future<bool> _hydrateAuthenticatedSession(int epoch) async {
    final client = _sessionClient;
    if (client == null) return false;
    try {
      final user = await client.getCurrentUser();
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
        await client.logout();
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
    final client = _sessionClient;
    if (client == null) {
      return (
        items: const <PasskeyInfo>[],
        supported: false,
        error: _initError,
        errorKey: _initErrorKey,
      );
    }
    try {
      final list = await client.listPasskeys();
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
      final client = _sessionClient;
      if (client == null) return;
      final user = await client.getCurrentUser();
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
    final client = _sessionClient;
    if (client == null) return;
    final user = await client.getCurrentUser();
    if (epoch != _sessionEpoch || isDisposed) return;
    _currentUser = user;
  }

  Future<void> _refreshPasskeys(int epoch) async {
    final client = _sessionClient;
    if (client == null) return;
    final items = await client.listPasskeys();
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
}
