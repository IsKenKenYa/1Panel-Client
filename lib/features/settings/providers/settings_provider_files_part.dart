part of 'settings_provider.dart';

extension SettingsProviderFiles on SettingsProvider {
  Future<bool> loadFileHistorySetting() async {
    _fileHistoryLoading = true;
    notifyListeners();
    try {
      final setting = await _service.getFileHistorySetting();
      if (isDisposed) return false;
      _fileHistoryEnabled = (setting?['enable']?.toString().toLowerCase() == 'enable');
      _fileHistoryMaxPerPath = int.tryParse(
        setting?['maxPerPath']?.toString() ?? '',
      );
      _fileHistoryDiskQuotaMB = int.tryParse(
        setting?['diskQuotaMB']?.toString() ?? '',
      );
      _fileHistoryLoading = false;
      notifyListeners();
      return true;
    } catch (e, stackTrace) {
      _fileHistoryLoading = false;
      if (!isDisposed) notifyListeners();
      _setError('加载文件历史设置', e, stackTrace: stackTrace);
      return false;
    }
  }

  Future<bool> updateFileHistorySetting({
    required bool enable,
    int? maxPerPath,
    int? diskQuotaMB,
  }) async {
    try {
      await _service.updateFileHistorySetting(
        enable: enable,
        maxPerPath: maxPerPath,
        diskQuotaMB: diskQuotaMB,
      );
      await loadFileHistorySetting();
      return true;
    } catch (e, stackTrace) {
      _setError('更新文件历史设置', e, stackTrace: stackTrace);
      return false;
    }
  }

  Future<bool> loadFilesAiSetting() async {
    try {
      final setting = await _service.getFilesAiSetting();
      if (isDisposed) return false;
      _filesAiEnabled =
          setting?['aiStatus']?.toString().toLowerCase() == 'enable';
      _filesAiAccountId = setting?['aiAccountId']?.toString();
      notifyListeners();
      return true;
    } catch (e, stackTrace) {
      _setError('加载文件 AI 设置', e, stackTrace: stackTrace);
      return false;
    }
  }

  Future<bool> updateFilesAiSetting({
    required bool enable,
    String? accountId,
  }) async {
    try {
      await _service.updateFilesAiSetting(
        enable: enable,
        accountId: accountId,
      );
      await loadFilesAiSetting();
      return true;
    } catch (e, stackTrace) {
      _setError('更新文件 AI 设置', e, stackTrace: stackTrace);
      return false;
    }
  }
}
