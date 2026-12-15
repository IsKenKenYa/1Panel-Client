part of 'settings_provider.dart';

extension SettingsProviderSystem on SettingsProvider {
  Future<void> loadSystemSettings() async {
    final generation = ++_loadGeneration;
    final hasData = _data.systemSettings != null;
    _loadError = null;
    _data = _data.copyWith(isLoading: !hasData, isRefreshing: hasData);
    notifyListeners();

    try {
      final settings = await _service.getSystemSettings();
      if (generation != _loadGeneration || isDisposed) return;
      if (settings == null) throw const FormatException('Missing panel settings');
      _data = _data.copyWith(
        systemSettings: settings,
        isLoading: false,
        isRefreshing: false,
        lastUpdated: DateTime.now(),
      );
      notifyListeners();
    } catch (e, stackTrace) {
      if (generation != _loadGeneration || isDisposed) return;
      _loadError = ErrorMessageUtils.userFacingMessage(e);
      _setError('加载系统设置', e, stackTrace: stackTrace);
    }
  }

  Future<bool> updateSystemSetting(String key, String value) async {
    try {
      final availableStatus = await _service.checkSettingsAvailable();
      if (!_isSystemSettingsAvailable(availableStatus)) {
        throw StateError('系统设置当前不可更新');
      }

      await _service.updateSystemSetting(key, value);
      await loadSystemSettings();
      return true;
    } catch (e, stackTrace) {
      _setError('更新系统设置', e, stackTrace: stackTrace);
      return false;
    }
  }

  Future<bool> updateProxySettings({
    String? proxyUrl,
    int? proxyPort,
  }) async {
    try {
      await _service.updateProxySettings(
        proxyUrl: proxyUrl,
        proxyPort: proxyPort,
      );
      await loadSystemSettings();
      return true;
    } catch (e, stackTrace) {
      _setError('更新代理设置', e, stackTrace: stackTrace);
      return false;
    }
  }

  Future<bool> updatePanelPort(int port) async {
    try {
      await _service.updatePanelPort(port);
      await loadSystemSettings();
      return true;
    } catch (e, stackTrace) {
      _setError('更新监听端口', e, stackTrace: stackTrace);
      return false;
    }
  }

  Future<bool> updateBindAddress(String? bindAddress) async {
    try {
      await _service.updateBindAddress(bindAddress);
      await loadSystemSettings();
      return true;
    } catch (e, stackTrace) {
      _setError('更新绑定地址', e, stackTrace: stackTrace);
      return false;
    }
  }

  Future<bool> loadNetworkInterfaces() async {
    try {
      final interfaces = await _service.getNetworkInterfaces();

      _data = _data.copyWith(networkInterfaces: interfaces);
      notifyListeners();
      return true;
    } catch (e, stackTrace) {
      _setError('加载网络接口', e, stackTrace: stackTrace);
      return false;
    }
  }

  Future<void> loadAuthSetting() async {
    try {
      final setting = await _service.getAuthSetting();
      _data = _data.copyWith(authSetting: setting);
      notifyListeners();
    } catch (e, stackTrace) {
      _setError('加载认证设置', e, stackTrace: stackTrace);
    }
  }

  Future<bool> loadDashboardMemo() async {
    _data = _data.copyWith(isMemoLoading: true);
    notifyListeners();

    try {
      final memo = await _service.getDashboardMemo();
      _data = _data.copyWith(
        dashboardMemo: memo,
        isMemoLoading: false,
      );
      notifyListeners();
      return true;
    } catch (e, stackTrace) {
      appLogger.eWithPackage(
        _settingsProviderPackage,
        'loadDashboardMemo failed',
        error: e,
        stackTrace: stackTrace,
      );
      _data = _data.copyWith(
        isMemoLoading: false,
        error: '加载仪表盘备忘录失败: ${ErrorMessageUtils.userFacingMessage(e)}',
      );
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateDashboardMemo(String content) async {
    _data = _data.copyWith(isMemoSaving: true, error: null);
    notifyListeners();

    try {
      await _service.updateDashboardMemo(content);
      _data = _data.copyWith(
        dashboardMemo: content,
        isMemoSaving: false,
      );
      notifyListeners();
      return true;
    } catch (e, stackTrace) {
      appLogger.eWithPackage(
        _settingsProviderPackage,
        'updateDashboardMemo failed',
        error: e,
        stackTrace: stackTrace,
      );
      _data = _data.copyWith(
        isMemoSaving: false,
        error: '更新仪表盘备忘录失败: ${ErrorMessageUtils.userFacingMessage(e)}',
      );
      notifyListeners();
      return false;
    }
  }
}
