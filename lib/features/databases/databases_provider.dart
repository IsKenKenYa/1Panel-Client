import 'package:flutter/foundation.dart';
import 'package:onepanel_client/core/presentation/safe_change_notifier.dart';
import 'package:onepanel_client/core/utils/error_message_utils.dart';
import 'package:onepanel_client/data/models/common_models.dart';
import 'package:onepanel_client/data/models/database_models.dart';
import 'package:onepanel_client/core/services/databases/databases_service.dart';

class DatabasesState {
  const DatabasesState({
    this.page = const PageResult<DatabaseListItem>(items: [], total: 0),
    this.targets = const <DatabaseListItem>[],
    this.selectedTarget,
    this.sourceFilter = DatabaseSourceFilter.all,
    this.isLoading = false,
    this.isLoadingTargets = false,
    this.error,
    this.query = '',
  });

  final PageResult<DatabaseListItem> page;
  final List<DatabaseListItem> targets;
  final DatabaseListItem? selectedTarget;
  final DatabaseSourceFilter sourceFilter;
  final bool isLoading;
  final bool isLoadingTargets;
  final String? error;
  final String query;

  List<DatabaseListItem> get items => page.items;

  List<DatabaseListItem> get visibleTargets {
    if (sourceFilter == DatabaseSourceFilter.all) {
      return targets;
    }
    final expected =
        sourceFilter == DatabaseSourceFilter.local ? 'local' : 'remote';
    return targets
        .where((item) => item.source.toLowerCase() == expected)
        .toList(growable: false);
  }
}

enum DatabaseSourceFilter {
  all,
  local,
  remote,
}

class DatabasesProvider extends ChangeNotifier with SafeChangeNotifier {
  DatabasesProvider({
    required this.scope,
    DatabasesService? service,
  }) : _service = service ?? DatabasesService();

  final DatabaseScope scope;
  final DatabasesService _service;

  DatabasesState _state = const DatabasesState();
  DatabasesState get state => _state;

  Future<void> load({String? query, bool forceRefresh = false}) async {
    if (isDisposed) return;
    _state = DatabasesState(
      page: _state.page,
      targets: _state.targets,
      selectedTarget: _state.selectedTarget,
      sourceFilter: _state.sourceFilter,
      isLoading: true,
      isLoadingTargets: _state.isLoadingTargets,
      query: query ?? _state.query,
    );
    notifyListeners();

    try {
      if (isDisposed) return;
      DatabaseListItem? selectedTarget = _state.selectedTarget;
      var targets = _state.targets;
      // Remote and Redis scopes don't support target selection (no multi-instance
      // concept), so skip the targets API call for those scopes.
      if (scope != DatabaseScope.remote &&
          scope != DatabaseScope.redis &&
          targets.isEmpty) {
        targets = await _service.loadDatabaseTargets(
          scope,
          forceRefresh: forceRefresh,
        );
        selectedTarget = targets.isEmpty ? null : targets.first;
      }
      final page = await _service.loadPage(
        scope: scope,
        targetDatabase: selectedTarget?.lookupName,
        query: query ?? _state.query,
        forceRefresh: forceRefresh,
      );
      if (isDisposed) return;
      _state = DatabasesState(
        page: page,
        targets: targets,
        selectedTarget: selectedTarget,
        sourceFilter: _state.sourceFilter,
        isLoading: false,
        query: query ?? _state.query,
      );
    } catch (e) {
      if (isDisposed) return;
      _state = DatabasesState(
        page: _state.page,
        targets: _state.targets,
        selectedTarget: _state.selectedTarget,
        sourceFilter: _state.sourceFilter,
        isLoading: false,
        isLoadingTargets: _state.isLoadingTargets,
        error: e.toString(),
        query: query ?? _state.query,
      );
    }
    notifyListeners();
  }

  Future<void> refresh({bool forceRefresh = false}) =>
      load(query: _state.query, forceRefresh: forceRefresh);

  Future<void> loadTargets({bool forceRefresh = false}) async {
    if (isDisposed) return;
    _state = DatabasesState(
      page: _state.page,
      targets: _state.targets,
      selectedTarget: _state.selectedTarget,
      sourceFilter: _state.sourceFilter,
      isLoading: _state.isLoading,
      isLoadingTargets: true,
      query: _state.query,
    );
    notifyListeners();

    try {
      final targets = await _service.loadDatabaseTargets(
        scope,
        forceRefresh: forceRefresh,
      );
      if (isDisposed) return;
      final selected = targets.isEmpty
          ? null
          : targets.firstWhere(
              (item) => item.lookupName == _state.selectedTarget?.lookupName,
              orElse: () => targets.first,
            );
      _state = DatabasesState(
        page: _state.page,
        targets: targets,
        selectedTarget: selected,
        sourceFilter: _state.sourceFilter,
        isLoading: _state.isLoading,
        query: _state.query,
      );
    } catch (e) {
      if (isDisposed) return;
      _state = DatabasesState(
        page: _state.page,
        targets: _state.targets,
        selectedTarget: _state.selectedTarget,
        sourceFilter: _state.sourceFilter,
        isLoading: _state.isLoading,
        error: e.toString(),
        query: _state.query,
      );
    }
    notifyListeners();
  }

  Future<void> selectTarget(DatabaseListItem? target) async {
    if (isDisposed) return;
    _state = DatabasesState(
      page: _state.page,
      targets: _state.targets,
      selectedTarget: target,
      sourceFilter: _state.sourceFilter,
      isLoading: _state.isLoading,
      query: _state.query,
    );
    notifyListeners();
    await load(query: _state.query);
  }

  Future<void> setSourceFilter(DatabaseSourceFilter filter) async {
    if (isDisposed) return;
    DatabaseListItem? selectedTarget = _state.selectedTarget;
    final visibleTargets = filter == DatabaseSourceFilter.all
        ? _state.targets
        : _state.targets
            .where(
              (item) =>
                  item.source.toLowerCase() ==
                  (filter == DatabaseSourceFilter.local ? 'local' : 'remote'),
            )
            .toList(growable: false);
    if (selectedTarget != null &&
        !visibleTargets
            .any((item) => item.lookupName == selectedTarget?.lookupName)) {
      selectedTarget = visibleTargets.isEmpty ? null : visibleTargets.first;
    }
    _state = DatabasesState(
      page: _state.page,
      targets: _state.targets,
      selectedTarget: selectedTarget,
      sourceFilter: filter,
      isLoading: _state.isLoading,
      isLoadingTargets: _state.isLoadingTargets,
      query: _state.query,
    );
    notifyListeners();
    await load(query: _state.query);
  }
}

class DatabaseDetailProvider extends ChangeNotifier with SafeChangeNotifier {
  DatabaseDetailProvider({
    required this.item,
    DatabasesService? service,
  }) : _service = service ?? DatabasesService();

  final DatabaseListItem item;
  final DatabasesService _service;

  bool? _redisCliAvailable;
  bool get redisCliAvailable => _redisCliAvailable ?? true;

  Future<void> loadRedisCliStatus() async {
    try {
      _redisCliAvailable = await _service.checkRedisCliAvailable();
      notifyListeners();
    } catch (_) {
      _redisCliAvailable = true;
    }
  }

  Future<bool> installRedisCli() async {
    try {
      await _service.installRedisCli();
      await loadRedisCliStatus();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<List<String>> checkDelete() async {
    try {
      return await _service.checkDeleteDatabase(item);
    } catch (_) {
      return const <String>[];
    }
  }

  Future<bool> delete() async {
    try {
      await _service.deleteDatabase(item);
      return true;
    } catch (error) {
      _error = ErrorMessageUtils.userFacingMessage(error);
      notifyListeners();
      return false;
    }
  }

  bool _isLoading = false;
  bool _isSubmitting = false;
  String? _error;
  DatabaseDetailData? _detail;

  bool get isLoading => _isLoading;
  bool get isSubmitting => _isSubmitting;
  String? get error => _error;
  DatabaseDetailData? get detail => _detail;

  List<String> _grantedUsers = const <String>[];
  List<String> get grantedUsers => _grantedUsers;

  Future<void> load({bool forceRefresh = false}) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      _detail = await _service.loadDetail(item, forceRefresh: forceRefresh);
      if (item.scope == DatabaseScope.mysql) {
        try {
          _grantedUsers = await _service.loadGrantedUsers(item);
        } catch (_) {
          _grantedUsers = const <String>[];
        }
      } else {
        _grantedUsers = const <String>[];
      }
    } catch (e) {
      _error = ErrorMessageUtils.userFacingMessage(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> updateDescription(String description) async {
    return _runSubmit(() async {
      await _service.updateDescription(item, description);
      await load();
    });
  }

  Future<bool> changePassword(String password) async {
    return _runSubmit(() async {
      await _service.changePassword(item, password);
      await load();
    });
  }

  Future<bool> bindUser({
    required String username,
    required String password,
  }) async {
    return _runSubmit(() async {
      await _service.bindUser(
        item,
        username: username,
        password: password,
      );
      await load();
    });
  }

  Future<bool> updateRedisConfig(Map<String, dynamic> payload) async {
    return _runSubmit(() async {
      await _service.updateRedisConfig(
        database: item.lookupName,
        payload: payload,
      );
      await load();
    });
  }

  Future<bool> updateRedisPersistence(Map<String, dynamic> payload) async {
    return _runSubmit(() async {
      await _service.updateRedisPersistence(
        database: item.lookupName,
        payload: payload,
      );
      await load();
    });
  }

  /// Runs a mutation action with submitting state management.
  /// The caller's action is expected to call load() on success to refresh data,
  /// which will trigger its own notifyListeners() cycle.
  Future<bool> _runSubmit(Future<void> Function() action) async {
    _isSubmitting = true;
    _error = null;
    notifyListeners();
    try {
      await action();
      return true;
    } catch (e) {
      _error = ErrorMessageUtils.userFacingMessage(e);
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }
}

class DatabaseFormProvider extends ChangeNotifier with SafeChangeNotifier {
  DatabaseFormProvider({DatabasesService? service})
      : _service = service ?? DatabasesService();

  final DatabasesService _service;

  bool _isSubmitting = false;
  String? _error;
  List<String> _errorMessages = const <String>[];
  bool _isLoadingOptions = false;
  List<DatabaseListItem> _databaseTargets = const <DatabaseListItem>[];

  bool get isSubmitting => _isSubmitting;
  String? get error => _error;
  List<String> get errorMessages => _errorMessages;
  bool get isLoadingOptions => _isLoadingOptions;
  List<DatabaseListItem> get databaseTargets => _databaseTargets;

  Future<void> loadDatabaseTargets(DatabaseScope scope) async {
    if (isDisposed) return;
    if (scope == DatabaseScope.remote) {
      _databaseTargets = const <DatabaseListItem>[];
      notifyListeners();
      return;
    }

    _isLoadingOptions = true;
    _error = null;
    _errorMessages = const <String>[];
    notifyListeners();
    try {
      _databaseTargets = await _service.loadDatabaseTargets(scope);
      if (isDisposed) return;
    } catch (e) {
      if (isDisposed) return;
      _error = ErrorMessageUtils.userFacingMessage(e);
      _errorMessages = _friendlyErrorMessages(_error!);
    } finally {
      if (!isDisposed) {
        _isLoadingOptions = false;
        notifyListeners();
      }
    }
  }

  Future<bool> submit(DatabaseFormInput input) async {
    if (isDisposed) return false;
    _isSubmitting = true;
    _error = null;
    _errorMessages = const <String>[];
    notifyListeners();
    try {
      await _service.submitForm(input);
      if (isDisposed) return false;
      return true;
    } catch (e) {
      if (isDisposed) return false;
      _error = ErrorMessageUtils.userFacingMessage(e);
      _errorMessages = _friendlyErrorMessages(_error!);
      return false;
    } finally {
      if (!isDisposed) {
        _isSubmitting = false;
        notifyListeners();
      }
    }
  }

  Future<bool> testRemote(DatabaseFormInput input) async {
    if (isDisposed) return false;
    _isSubmitting = true;
    _error = null;
    _errorMessages = const <String>[];
    notifyListeners();
    try {
      return await _service.testRemoteConnection(input);
    } catch (e) {
      if (isDisposed) return false;
      _error = ErrorMessageUtils.userFacingMessage(e);
      _errorMessages = _friendlyErrorMessages(_error!);
      return false;
    } finally {
      if (!isDisposed) {
        _isSubmitting = false;
        notifyListeners();
      }
    }
  }

  /// Parses Go backend validation errors of the form
  /// `Key: 'Foo.Bar' Error:Field validation for 'Bar' failed on the 'required' tag`
  /// into human-readable messages.
  List<String> _friendlyErrorMessages(String raw) {
    final fieldMappings = <String, String>{
      'Name': 'Name',
      'Username': 'Username',
      'Password': 'Password',
      'Format': 'Format',
      'Permission': 'Permission',
      'Address': 'Address',
      'Port': 'Port',
    };

    final regex = RegExp(
      r"Key: '.*?\.(\w+)' Error:Field validation for '.*?' failed on the '(\w+)' tag",
    );
    final matches = regex.allMatches(raw).toList(growable: false);
    if (matches.isEmpty) {
      return <String>[raw];
    }

    return matches.map((match) {
      final field = fieldMappings[match.group(1)] ?? match.group(1)!;
      final tag = match.group(2);
      if (tag == 'required') {
        return '$field is required.';
      }
      return '$field validation failed.';
    }).toList(growable: false);
  }
}
