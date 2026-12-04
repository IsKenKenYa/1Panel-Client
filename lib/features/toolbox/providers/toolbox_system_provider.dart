import 'package:onepanel_client/features/toolbox/services/toolbox_system_service.dart';
import 'package:onepanel_client/data/models/common_models.dart';
import 'package:onepanel_client/data/models/toolbox_models.dart';

import 'toolbox_snapshot_provider.dart';

/// 系统清理面板的状态：可清理项、树形结构、历史记录与选中集合。
class ToolboxSystemProvider extends ToolboxSnapshotProvider {
  ToolboxSystemProvider({ToolboxSystemService? service})
      : _service = service ?? ToolboxSystemService();

  final ToolboxSystemService _service;

  List<CleanData> _cleanData = const <CleanData>[];
  List<CleanTree> _cleanTree = const <CleanTree>[];
  PageResult<CleanLog>? _logs;
  final Set<String> _selected = <String>{};

  List<CleanData> get cleanData => _cleanData;
  List<CleanTree> get cleanTree => _cleanTree;
  PageResult<CleanLog>? get logs => _logs;
  Set<String> get selected => _selected;
  bool get hasSelection => _selected.isNotEmpty;

  Future<void> load({bool silent = false}) {
    clearFailure();
    return loadSnapshot(
      fetch: _service.loadSnapshot,
      apply: (snapshot) {
        _cleanData = snapshot.cleanData;
        _cleanTree = snapshot.cleanTree;
        _logs = snapshot.cleanLogs;
        _selected.removeWhere(
          (path) => !_cleanData.any((item) => item.path == path),
        );
      },
      logPackage: 'features.toolbox.providers.toolbox_system',
      silent: silent,
    );
  }

  @override
  Future<void> reloadAfterMutation() => load(silent: true);

  void toggle(String path) {
    if (_selected.contains(path)) {
      _selected.remove(path);
    } else {
      _selected.add(path);
    }
    notifyListeners();
  }

  void toggleAll() {
    if (_selected.length == _cleanData.length) {
      _selected.clear();
    } else {
      _selected
        ..clear()
        ..addAll(_cleanData.map((item) => item.path).whereType<String>());
    }
    notifyListeners();
  }

  Future<bool> cleanSelected() {
    if (_selected.isEmpty) {
      return Future<bool>.value(false);
    }
    final paths = _selected.toList(growable: false);
    return runMutation(
      action: () async {
        await _service.clean(paths);
        _selected.clear();
      },
      logPackage: 'features.toolbox.providers.toolbox_system',
      logMessage: '提交系统清理失败',
    );
  }

  Future<bool> scan() {
    return runMutation(
      action: _service.scan,
      logPackage: 'features.toolbox.providers.toolbox_system',
      logMessage: '提交系统扫描失败',
    );
  }
}
