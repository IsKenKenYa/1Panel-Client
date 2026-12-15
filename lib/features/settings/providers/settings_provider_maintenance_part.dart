part of 'settings_provider.dart';

extension SettingsProviderMaintenance on SettingsProvider {
  Future<void> loadUpgradeInfo() async {
    try {
      final upgradeInfo = await _service.getUpgradeInfo();

      _data = _data.copyWith(upgradeInfo: upgradeInfo);
      notifyListeners();
    } catch (e, stackTrace) {
      _setError('加载升级信息', e, stackTrace: stackTrace);
    }
  }

  Future<void> loadSnapshots() async {
    try {
      final result = await _service.searchSnapshots();
      _data = _data.copyWith(snapshots: result?['items'] as List<dynamic>?);
      notifyListeners();
    } catch (e, stackTrace) {
      _setError('加载快照列表', e, stackTrace: stackTrace);
    }
  }

  Future<bool> createSnapshot({
    String? description,
    required String sourceAccountIDs,
    required int downloadAccountID,
  }) async {
    appLogger.dWithPackage(
      _settingsProviderPackage,
      'createSnapshot: source=$sourceAccountIDs download=$downloadAccountID',
    );
    try {
      await _service.createSnapshot(
        description: description,
        sourceAccountIDs: sourceAccountIDs,
        downloadAccountID: downloadAccountID,
      );
      await loadSnapshots();
      return true;
    } catch (e, stackTrace) {
      _setError('创建快照', e, stackTrace: stackTrace);
      return false;
    }
  }

  Future<List<Map<String, dynamic>>?> loadBackupAccountOptions() async {
    try {
      final result = await _service.getBackupAccountOptions();
      appLogger.dWithPackage(
        _settingsProviderPackage,
        'loadBackupAccountOptions count=${result?.length ?? 0}',
      );
      return result;
    } catch (e, stackTrace) {
      _setError('加载备份账户选项', e, stackTrace: stackTrace);
      return null;
    }
  }

  Future<bool> deleteSnapshot(List<int> ids) async {
    try {
      await _service.deleteSnapshot(ids);
      await loadSnapshots();
      return true;
    } catch (e, stackTrace) {
      _setError('删除快照', e, stackTrace: stackTrace);
      return false;
    }
  }

  // recover/rollback may restart the server, so we don't call loadSnapshots()
  // afterwards -- an immediate refresh would be unreliable.
  Future<bool> recoverSnapshot(int id) async {
    try {
      await _service.recoverSnapshot(id);
      return true;
    } catch (e, stackTrace) {
      _setError('恢复快照', e, stackTrace: stackTrace);
      return false;
    }
  }

  Future<bool> rollbackSnapshot(int id) async {
    try {
      await _service.rollbackSnapshot(id);
      return true;
    } catch (e, stackTrace) {
      _setError('回滚快照', e, stackTrace: stackTrace);
      return false;
    }
  }

  Future<bool> importSnapshot({
    required int backupAccountID,
    required List<String> names,
    String? description,
  }) async {
    try {
      await _service.importSnapshot(
        backupAccountID: backupAccountID,
        names: names,
        description: description,
      );
      await loadSnapshots();
      return true;
    } catch (e, stackTrace) {
      _setError('导入快照', e, stackTrace: stackTrace);
      return false;
    }
  }

  Future<bool> updateSnapshotDescription(int id, String description) async {
    try {
      await _service.updateSnapshotDescription(id, description);
      await loadSnapshots();
      return true;
    } catch (e, stackTrace) {
      _setError('更新快照描述', e, stackTrace: stackTrace);
      return false;
    }
  }

  Future<bool> upgrade({String? version}) async {
    try {
      await _service.upgrade(version: version);
      return true;
    } catch (e, stackTrace) {
      _setError('执行升级', e, stackTrace: stackTrace);
      return false;
    }
  }

  Future<List<dynamic>?> getUpgradeReleases() async {
    try {
      return await _service.getUpgradeReleases();
    } catch (e, stackTrace) {
      _setError('获取升级版本列表', e, stackTrace: stackTrace);
      return null;
    }
  }

  Future<String?> getReleaseNotes(String version) async {
    try {
      return await _service.getReleaseNotes(version);
    } catch (e, stackTrace) {
      _setError('获取发布说明', e, stackTrace: stackTrace);
      return null;
    }
  }
}
