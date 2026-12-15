import 'package:onepanel_client/core/services/toolbox/toolbox_system_service.dart';
import 'package:onepanel_client/data/models/toolbox_models.dart';

import 'toolbox_snapshot_provider.dart';

/// 系统清理面板的状态：扫描结果、可清理项与选中集合。
class ToolboxSystemProvider extends ToolboxSnapshotProvider {
  ToolboxSystemProvider({ToolboxSystemService? service})
      : _service = service ?? ToolboxSystemService();

  final ToolboxSystemService _service;

  CleanData? _cleanData;
  final Set<String> _selected = <String>{};

  CleanData? get cleanData => _cleanData;

  /// 可清理节点：六类树中 `canDelete` 为 true 的全部节点（含子节点）。
  List<CleanTree> get cleanableItems {
    final data = _cleanData;
    if (data == null) {
      return const <CleanTree>[];
    }
    final items = <CleanTree>[];
    void collect(List<CleanTree> nodes) {
      for (final node in nodes) {
        if (node.canDelete) {
          items.add(node);
        }
        if (node.children.isNotEmpty) {
          collect(node.children);
        }
      }
    }

    collect(data.systemClean);
    collect(data.backupClean);
    collect(data.uploadClean);
    collect(data.downloadClean);
    collect(data.systemLogClean);
    collect(data.containerClean);
    return List<CleanTree>.unmodifiable(items);
  }

  Set<String> get selected => _selected;
  bool get hasSelection => _selected.isNotEmpty;

  static String selectionKey(CleanTree node) =>
      '${node.type ?? ''}|${node.name ?? node.id ?? node.label ?? ''}';

  bool isSelected(CleanTree node) => _selected.contains(selectionKey(node));

  Future<void> load({bool silent = false}) {
    clearFailure();
    return loadSnapshot(
      fetch: _service.loadSnapshot,
      apply: (snapshot) {
        _cleanData = snapshot.cleanData;
        _syncDefaultSelection();
      },
      logPackage: 'features.toolbox.providers.toolbox_system',
      silent: silent,
    );
  }

  @override
  Future<void> reloadAfterMutation() => load(silent: true);

  void _syncDefaultSelection() {
    _selected
      ..clear()
      ..addAll(
        cleanableItems
            .where((item) => item.isCheck)
            .map(selectionKey)
            .where((key) => key.isNotEmpty),
      );
  }

  void toggle(CleanTree item) {
    final key = selectionKey(item);
    if (key.isEmpty) {
      return;
    }
    if (!_selected.remove(key)) {
      _selected.add(key);
    }
    notifyListeners();
  }

  void toggleAll() {
    final items = cleanableItems;
    if (_selected.length == items.length) {
      _selected.clear();
    } else {
      _selected
        ..clear()
        ..addAll(items.map(selectionKey).where((key) => key.isNotEmpty));
    }
    notifyListeners();
  }

  List<Clean> get _selectedPayload {
    final items = cleanableItems;
    return <Clean>[
      for (final item in items)
        if (_selected.contains(selectionKey(item)))
          Clean(treeType: item.type, name: item.name, size: item.size),
    ];
  }

  Future<bool> cleanSelected() {
    final payload = _selectedPayload;
    if (payload.isEmpty) {
      return Future<bool>.value(false);
    }
    return runMutation(
      action: () async {
        await _service.clean(payload);
        _selected.clear();
      },
      logPackage: 'features.toolbox.providers.toolbox_system',
      logMessage: '提交系统清理失败',
    );
  }

  Future<bool> scan() {
    return runMutation(
      action: () async {
        _cleanData = await _service.scan();
        _syncDefaultSelection();
      },
      logPackage: 'features.toolbox.providers.toolbox_system',
      logMessage: '提交系统扫描失败',
      reload: false,
    );
  }
}
