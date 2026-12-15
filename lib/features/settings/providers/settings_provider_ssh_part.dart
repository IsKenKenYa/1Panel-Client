part of 'settings_provider.dart';

extension SettingsProviderSsh on SettingsProvider {
  Future<bool> loadSSHConnection() async {
    try {
      final connection = await _service.getSSHConnection();
      _data = _data.copyWith(sshConnection: connection);
      notifyListeners();
      return true;
    } catch (e, stackTrace) {
      _setError('加载SSH连接', e, stackTrace: stackTrace);
      return false;
    }
  }

  Future<bool> checkLocalSshConnection() async {
    try {
      return await _service.checkLocalSshConnection();
    } catch (e, stackTrace) {
      _setError('测试本地 SSH 连接', e, stackTrace: stackTrace);
      return false;
    }
  }

  Future<bool> saveSSHConnection({
    String? host,
    int? port,
    String? user,
    String? password,
    String? privateKey,
    String? passPhrase,
  }) async {
    try {
      final authMode =
          (privateKey != null && privateKey.trim().isNotEmpty) ? 'key' : 'password';
      await _service.saveSSHConnection(
        addr: host,
        port: port,
        user: user,
        authMode: authMode,
        password: password,
        privateKey: privateKey,
        passPhrase: passPhrase,
        localSSHConnShow: _data.sshConnection?.localSSHConnShow,
      );
      await loadSSHConnection();
      return true;
    } catch (e, stackTrace) {
      _setError('保存SSH连接', e, stackTrace: stackTrace);
      return false;
    }
  }

  Future<bool> checkSSHConnection({
    String? host,
    int? port,
    String? user,
    String? authMode,
    String? password,
    String? privateKey,
    String? passPhrase,
  }) async {
    try {
      return await _service.checkSSHConnection(
        addr: host,
        port: port,
        user: user,
        authMode: authMode,
        password: password,
        privateKey: privateKey,
        passPhrase: passPhrase,
      );
    } catch (e, stackTrace) {
      _setError('测试SSH连接', e, stackTrace: stackTrace);
      return false;
    }
  }

  Future<bool> updateDefaultSSHConnectionVisibility({
    required bool visible,
    bool withReset = false,
  }) async {
    try {
      await _service.updateDefaultSSHConnection(
        visible: visible,
        withReset: withReset,
      );
      await loadSSHConnection();
      return true;
    } catch (e, stackTrace) {
      _setError('更新默认SSH连接显示', e, stackTrace: stackTrace);
      return false;
    }
  }
}
