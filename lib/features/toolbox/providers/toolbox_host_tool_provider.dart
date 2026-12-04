import 'package:onepanel_client/data/models/host_tool_models.dart';
import 'package:onepanel_client/features/toolbox/services/toolbox_host_tool_service.dart';

import 'toolbox_snapshot_provider.dart';

class ToolboxHostToolProvider extends ToolboxSnapshotProvider {
  ToolboxHostToolProvider({ToolboxHostToolService? service, String? serverId})
      : _service = service ?? ToolboxHostToolService(serverId: serverId);

  final ToolboxHostToolService _service;

  SupervisorServiceInfo _serviceInfo = const SupervisorServiceInfo();
  String _configContent = '';
  List<HostToolProcessConfig> _processes = const <HostToolProcessConfig>[];

  SupervisorServiceInfo get serviceInfo => _serviceInfo;
  String get configContent => _configContent;
  List<HostToolProcessConfig> get processes => _processes;

  Future<void> load() {
    clearFailure();
    return loadSnapshot(
      fetch: _service.loadSnapshot,
      apply: (snapshot) {
        _serviceInfo = snapshot.serviceInfo;
        _configContent = snapshot.configContent;
        _processes = snapshot.processes;
      },
      logPackage: 'features.toolbox.providers.toolbox_host_tool',
    );
  }

  Future<bool> initSupervisor({
    required String configPath,
    required String serviceName,
  }) {
    return _mutate(
      () => _service.initSupervisor(
        configPath: configPath,
        serviceName: serviceName,
      ),
    );
  }

  Future<bool> operateSupervisor(String operate) {
    return _mutate(() => _service.operateSupervisor(operate));
  }

  Future<bool> saveSupervisorConfig(String content) {
    return _mutate(() => _service.saveSupervisorConfig(content));
  }

  Future<bool> saveProcess(HostToolProcessConfigRequest request) {
    return _mutate(() => _service.saveProcess(request));
  }

  Future<bool> operateProcess({
    required String name,
    required String operate,
  }) {
    return _mutate(
      () => _service.operateProcess(name: name, operate: operate),
    );
  }

  Future<String?> loadProcessFile({
    required String name,
    required String file,
  }) async {
    if (isDisposed) return null;
    try {
      clearFailure();
      notifyListeners();
      return await _service.loadProcessFile(name: name, file: file);
    } catch (error, stackTrace) {
      recordFailure(
        error,
        logPackage: 'features.toolbox.providers.toolbox_host_tool',
        logMessage: 'load process file failed',
        stackTrace: stackTrace,
      );
      notifyListeners();
      return null;
    }
  }

  Future<bool> clearProcessFile({
    required String name,
    required String file,
  }) {
    return _mutate(() => _service.clearProcessFile(name: name, file: file));
  }

  Future<bool> updateProcessFile({
    required String name,
    required String file,
    required String content,
  }) {
    return _mutate(
      () =>
          _service.updateProcessFile(name: name, file: file, content: content),
    );
  }

  @override
  Future<void> reloadAfterMutation() => load();

  String _processFileContent = '';
  String get processFileContent => _processFileContent;

  /// 按文件类型读取进程文件内容。
  Future<String?> readProcessFile({
    required String name,
    required String file,
  }) async {
    clearFailure();
    try {
      _processFileContent = await _service.readProcessFile(name: name, file: file);
      notifyListeners();
      return _processFileContent;
    } catch (error, stackTrace) {
      recordFailure(
        error,
        logPackage: 'features.toolbox.providers.toolbox_host_tool',
        logMessage: 'read process file failed',
        stackTrace: stackTrace,
      );
      return null;
    }
  }

  Future<bool> _mutate(Future<void> Function() action) {
    return runMutation(
      action: action,
      logPackage: 'features.toolbox.providers.toolbox_host_tool',
      logMessage: 'host tool mutation failed',
    );
  }
}
