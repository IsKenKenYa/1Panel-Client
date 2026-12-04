import 'toolbox_snapshot_provider.dart';
import 'package:onepanel_client/data/models/toolbox_models.dart';
import 'package:onepanel_client/features/toolbox/services/toolbox_fail2ban_service.dart';

class ToolboxFail2banProvider extends ToolboxSnapshotProvider {
  ToolboxFail2banProvider({ToolboxFail2banService? service, String? serverId})
      : _service = service ?? ToolboxFail2banService(serverId: serverId);

  final ToolboxFail2banService _service;

  bool _isSaving = false;
  bool _isOperating = false;
  Fail2banBaseInfo _baseInfo = const Fail2banBaseInfo();
  String _configText = '';
  List<Fail2banRecord> _records = const <Fail2banRecord>[];

  bool get isSaving => _isSaving;
  bool get isOperating => _isOperating;
  bool get isBusy => _isSaving || _isOperating;
  Fail2banBaseInfo get baseInfo => _baseInfo;
  String get configText => _configText;
  List<Fail2banRecord> get records => _records;

  Future<void> load({bool silent = false}) {
    clearFailure();
    return loadSnapshot(
      fetch: _service.loadSnapshot,
      apply: (snapshot) {
        _baseInfo = snapshot.baseInfo;
        _configText = snapshot.configText;
        _records = snapshot.records;
      },
      logPackage: 'features.toolbox.providers.toolbox_fail2ban',
      silent: silent,
    );
  }

  Future<bool> saveConfig({
    required String bantime,
    required String findtime,
    required String maxretry,
    required String port,
    required bool isEnable,
  }) async {
    if (isDisposed) return false;
    _isSaving = true;
    clearFailure();
    notifyListeners();

    try {
      await _service.saveConfig(
        bantime: bantime.trim(),
        findtime: findtime.trim(),
        maxretry: maxretry.trim(),
        port: port.trim(),
        isEnable: isEnable,
        current: _baseInfo,
      );
      await load(silent: true);
      return true;
    } catch (error, stackTrace) {
      recordFailure(
        error,
        logPackage: 'features.toolbox.providers.toolbox_fail2ban',
        logMessage: 'save fail2ban config failed',
        stackTrace: stackTrace,
      );
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<bool> toggle(bool enabled) {
    return _operate(enabled ? 'enable' : 'disable');
  }

  Future<bool> restart() {
    return _operate('restart');
  }

  Future<bool> start() {
    return _operate('start');
  }

  Future<bool> stop() {
    return _operate('stop');
  }

  Future<bool> operateSshd({
    required String operate,
    List<String> ips = const <String>[],
  }) async {
    if (isDisposed) return false;
    _isOperating = true;
    clearFailure();
    notifyListeners();

    try {
      await _service.operateSshd(operate: operate, ips: ips);
      await load(silent: true);
      return true;
    } catch (error, stackTrace) {
      recordFailure(
        error,
        logPackage: 'features.toolbox.providers.toolbox_fail2ban',
        logMessage: 'operate fail2ban sshd failed',
        stackTrace: stackTrace,
      );
      return false;
    } finally {
      _isOperating = false;
      notifyListeners();
    }
  }

  Future<bool> _operate(String operation) async {
    if (isDisposed) return false;
    _isOperating = true;
    clearFailure();
    notifyListeners();

    try {
      await _service.operate(operation);
      await load(silent: true);
      return true;
    } catch (error, stackTrace) {
      recordFailure(
        error,
        logPackage: 'features.toolbox.providers.toolbox_fail2ban',
        logMessage: 'operate fail2ban failed',
        stackTrace: stackTrace,
      );
      return false;
    } finally {
      _isOperating = false;
      notifyListeners();
    }
  }

  /// 按配置文件原文保存 Fail2ban 配置。
  Future<bool> saveRawConfig(String conf) {
    return runMutation(
      action: () => _service.saveConfigText(conf),
      logPackage: 'features.toolbox.providers.toolbox_fail2ban',
      logMessage: 'save fail2ban raw config failed',
    );
  }

  @override
  Future<void> reloadAfterMutation() => load(silent: true);
}
