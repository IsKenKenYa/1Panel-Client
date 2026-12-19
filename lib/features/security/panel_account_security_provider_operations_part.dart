part of 'panel_account_security_provider.dart';

extension PanelAccountSecurityOperations on PanelAccountSecurityProvider {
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
      final client = _sessionClient;
      if (client == null) return false;
      final setup = await client.loadMfaSetup(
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
      final client = _sessionClient;
      if (client == null) return false;
      await client.bindMfa(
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
      final client = _sessionClient;
      if (client == null) return false;
      await client.closeMfa();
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
      final client = _sessionClient;
      if (client == null) return false;
      final begin = await client.beginPasskeyRegister(name);
      if (epoch != _sessionEpoch || isDisposed) return false;
      final publicKey = PasskeyService.normalizeRegisterPublicKey(
        Map<String, dynamic>.from(begin.publicKey as Map),
      );
      final credential = await _passkeyService.registerCredential(publicKey);
      if (epoch != _sessionEpoch || isDisposed) return false;
      await client.finishPasskeyRegister(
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
      final client = _sessionClient;
      if (client == null) return false;
      await client.deletePasskey(id);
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
      final client = _sessionClient;
      if (client != null) {
        remoteRevoked = await client.logout();
      }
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
}
