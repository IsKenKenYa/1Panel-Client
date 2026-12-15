import 'package:flutter/material.dart';
import 'package:onepanel_client/core/presentation/safe_change_notifier.dart';
import 'package:onepanel_client/core/presentation/async_state_notifier.dart';
import 'package:onepanel_client/core/services/logger/logger_service.dart';
import 'package:onepanel_client/data/models/system_group_models.dart';
import 'package:onepanel_client/core/services/group_service.dart';

/// 分组选择能力的共享状态：多个功能模块都要为实体挑选所属分组。
///
/// 归属 `lib/shared/group` 而不是 `lib/features/group`，因为命令、计划任务、
/// 主机资产与脚本库都依赖它，留在功能模块内会形成横向依赖。
class GroupOptionsProvider extends ChangeNotifier with SafeChangeNotifier, AsyncStateNotifier {
  GroupOptionsProvider({
    GroupService? service,
  }) : _service = service ?? GroupService();

  final GroupService _service;

  String? _groupType;
  int? _selectedGroupId;
  List<GroupInfo> _groups = const <GroupInfo>[];
  bool _isMutating = false;
  bool _allowEmptySelection = false;

  String? get groupType => _groupType;
  int? get selectedGroupId => _selectedGroupId;
  List<GroupInfo> get groups => _groups;
  bool get isMutating => _isMutating;

  Future<void> initialize({
    required String groupType,
    int? selectedGroupId,
    bool allowEmptySelection = false,
  }) async {
    _groupType = groupType;
    _selectedGroupId = selectedGroupId;
    _allowEmptySelection = allowEmptySelection;
    await load();
  }

  Future<void> load({bool forceRefresh = false}) async {
    final type = _groupType;
    if (type == null) {
      return;
    }

    appLogger.dWithPackage(
      'shared.group.providers.group_options',
      'load: type=$type, forceRefresh=$forceRefresh',
    );
    setLoading();
    try {
      _groups = await _service.listGroups(type, forceRefresh: forceRefresh);
      if (!_allowEmptySelection) {
        _selectedGroupId ??= _groups.firstOrNull?.id;
      }
      setSuccess(isEmpty: _groups.isEmpty);
    } catch (error, stackTrace) {
      appLogger.eWithPackage(
        'shared.group.providers.group_options',
        'load failed',
        error: error,
        stackTrace: stackTrace,
      );
      _groups = const <GroupInfo>[];
      setError(error);
    }
  }

  Future<void> createGroup(String name) async {
    final type = _requireType();
    await _runMutation(() async {
      _groups = await _service.createGroup(type: type, name: name);
      _selectedGroupId = _matchByName(name)?.id ?? _selectedGroupId;
    });
  }

  Future<void> updateGroup({
    required int id,
    required String name,
    bool isDefault = false,
  }) async {
    final type = _requireType();
    await _runMutation(() async {
      _groups = await _service.updateGroup(
        id: id,
        type: type,
        name: name,
        isDefault: isDefault,
      );
      _selectedGroupId = id;
    });
  }

  Future<void> deleteGroup(int id) async {
    final type = _requireType();
    await _runMutation(() async {
      _groups = await _service.deleteGroup(id: id, type: type);
      if (_selectedGroupId == id) {
        _selectedGroupId = _groups.firstOrNull?.id;
      }
    });
  }

  Future<void> _runMutation(Future<void> Function() action) async {
    _isMutating = true;
    clearError(notify: false);
    notifyListeners();
    try {
      await action();
      setSuccess(isEmpty: _groups.isEmpty, notify: false);
    } catch (error, stackTrace) {
      appLogger.eWithPackage(
        'shared.group.providers.group_options',
        'mutation failed',
        error: error,
        stackTrace: stackTrace,
      );
      setError(error, notify: false);
    } finally {
      _isMutating = false;
      notifyListeners();
    }
  }

  String _requireType() {
    final type = _groupType;
    if (type == null) {
      throw StateError('groupType has not been initialized');
    }
    return type;
  }

  GroupInfo? _matchByName(String name) {
    final normalized = name.trim().toLowerCase();
    for (final group in _groups) {
      if ((group.name ?? '').trim().toLowerCase() == normalized) {
        return group;
      }
    }
    return null;
  }
}

extension<T> on List<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
