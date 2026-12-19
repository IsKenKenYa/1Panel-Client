import 'package:flutter/foundation.dart';
import 'package:onepanel_client/core/utils/error_message_utils.dart';
import 'package:onepanel_client/core/presentation/safe_change_notifier.dart';
import 'package:onepanel_client/data/models/database_models.dart';
import 'package:onepanel_client/core/services/databases/database_user_service.dart';

class DatabaseUsersState {
  const DatabaseUsersState({
    this.isLoading = false,
    this.isSubmitting = false,
    this.error,
    this.context,
    this.users = const <Map<String, dynamic>>[],
    this.pgUsers = const <PostgresqlUser>[],
  });

  final bool isLoading;
  final bool isSubmitting;
  final String? error;
  final DatabaseUserContext? context;
  final List<Map<String, dynamic>> users;
  final List<PostgresqlUser> pgUsers;
}

class DatabaseUsersProvider extends ChangeNotifier with SafeChangeNotifier {
  DatabaseUsersProvider({
    required this.item,
    DatabaseUserService? service,
  }) : _service = service ?? DatabaseUserService();

  final DatabaseListItem item;
  final DatabaseUserService _service;

  DatabaseUsersState _state = const DatabaseUsersState();
  DatabaseUsersState get state => _state;

  Future<void> load() async {
    _state = DatabaseUsersState(
      isLoading: true,
      users: _state.users,
      pgUsers: _state.pgUsers,
    );
    notifyListeners();
    try {
      final context = await _service.loadContext(item);
      var users = _state.users;
      var pgUsers = _state.pgUsers;
      // V2 新体系：MySQL 用户列表来自 /databases/users/search。
      if (item.scope == DatabaseScope.mysql) {
        users = await _service.listMysqlUsers(item);
      } else if (item.scope == DatabaseScope.postgresql) {
        pgUsers = await _service.listPostgresqlUsers(item);
      }
      _state = DatabaseUsersState(
        context: context,
        users: users,
        pgUsers: pgUsers,
      );
    } catch (e) {
      _state = DatabaseUsersState(
        error: ErrorMessageUtils.userFacingMessage(e),
        users: _state.users,
        pgUsers: _state.pgUsers,
      );
    }
    notifyListeners();
  }

  Future<bool> bindUser({
    required String username,
    required String password,
    String permission = '%',
    bool superUser = false,
  }) async {
    return _runMutation(() async {
      await _service.bindUser(
        item,
        username: username,
        password: password,
        permission: permission,
        superUser: superUser,
      );
      // Optimistically update the context with the new username instead of
      // re-fetching from the server, to avoid an extra round-trip.
      final nextContext =
          (_state.context ?? await _service.loadContext(item)).copyWith(
        currentUsername: username,
        superUser: superUser,
      );
      _state = DatabaseUsersState(
        context: nextContext,
        users: item.scope == DatabaseScope.mysql
            ? await _service.listMysqlUsers(item)
            : _state.users,
        pgUsers: item.scope == DatabaseScope.postgresql
            ? await _service.listPostgresqlUsers(item)
            : _state.pgUsers,
      );
      notifyListeners();
    });
  }

  /// 删除 MySQL 用户（V2 新体系）。
  Future<bool> deleteMysqlUser(Map<String, dynamic> user) async {
    final username = user['username']?.toString() ?? '';
    final host = user['host']?.toString() ?? '%';
    if (username.isEmpty) return false;
    return _runMutation(() async {
      await _service.deleteMysqlUser(
        item,
        username: username,
        host: host,
      );
      _state = DatabaseUsersState(
        context: _state.context,
        users: await _service.listMysqlUsers(item),
        pgUsers: _state.pgUsers,
      );
    });
  }

  /// 检查 MySQL 用户改密影响的应用列表（V2.6.1）。
  Future<List<String>> checkMysqlUserPassword({
    required Map<String, dynamic> user,
    required String newHost,
  }) async {
    final username = user['username']?.toString() ?? '';
    final host = user['host']?.toString() ?? '%';
    if (username.isEmpty || newHost.isEmpty) return const <String>[];
    try {
      return await _service.checkMysqlUserPassword(
        item,
        username: username,
        host: host,
        newHost: newHost,
      );
    } catch (e) {
      _state = DatabaseUsersState(
        context: _state.context,
        users: _state.users,
        pgUsers: _state.pgUsers,
        error: ErrorMessageUtils.userFacingMessage(e),
      );
      notifyListeners();
      return const <String>[];
    }
  }

  /// 修改 MySQL 用户密码（V2 新体系）。
  Future<bool> changeMysqlUserPassword({
    required Map<String, dynamic> user,
    required String password,
  }) async {
    final username = user['username']?.toString() ?? '';
    final host = user['host']?.toString() ?? '%';
    if (username.isEmpty || password.isEmpty) return false;
    return _runMutation(() async {
      await _service.changeMysqlUserPassword(
        item,
        username: username,
        host: host,
        password: password,
      );
      _state = DatabaseUsersState(
        context: _state.context,
        users: await _service.listMysqlUsers(item),
        pgUsers: _state.pgUsers,
      );
    });
  }

  Future<bool> createPostgresqlUser({
    required String username,
    required String password,
    String description = '',
    bool superUser = false,
  }) async {
    if (username.isEmpty || password.isEmpty) return false;
    return _runMutation(() async {
      await _service.createPostgresqlUser(
        item,
        username: username,
        password: password,
        description: description,
        superUser: superUser,
      );
      _state = DatabaseUsersState(
        context: _state.context,
        users: _state.users,
        pgUsers: await _service.listPostgresqlUsers(item),
      );
    });
  }

  Future<bool> updatePostgresqlUser({
    required String username,
    String description = '',
    required bool superUser,
  }) async {
    if (username.isEmpty) return false;
    return _runMutation(() async {
      await _service.updatePostgresqlUser(
        item,
        username: username,
        description: description,
        superUser: superUser,
      );
      _state = DatabaseUsersState(
        context: _state.context,
        users: _state.users,
        pgUsers: await _service.listPostgresqlUsers(item),
      );
    });
  }

  Future<List<String>> checkPostgresqlUserPassword(String username) async {
    if (username.isEmpty) return const <String>[];
    try {
      return await _service.checkPostgresqlUserPassword(
        item,
        username: username,
      );
    } catch (e) {
      _state = DatabaseUsersState(
        context: _state.context,
        users: _state.users,
        pgUsers: _state.pgUsers,
        error: ErrorMessageUtils.userFacingMessage(e),
      );
      notifyListeners();
      return const <String>[];
    }
  }

  Future<bool> changePostgresqlUserPassword({
    required String username,
    required String password,
  }) async {
    if (username.isEmpty || password.isEmpty) return false;
    return _runMutation(() async {
      await _service.changePostgresqlUserPassword(
        item,
        username: username,
        password: password,
      );
      _state = DatabaseUsersState(
        context: _state.context,
        users: _state.users,
        pgUsers: await _service.listPostgresqlUsers(item),
      );
    });
  }

  Future<bool> savePostgresqlUserPassword({
    required String username,
    required String password,
  }) async {
    if (username.isEmpty || password.isEmpty) return false;
    return _runMutation(() async {
      await _service.savePostgresqlUserPassword(
        item,
        username: username,
        password: password,
      );
      _state = DatabaseUsersState(
        context: _state.context,
        users: _state.users,
        pgUsers: await _service.listPostgresqlUsers(item),
      );
    });
  }

  Future<bool> deletePostgresqlUser(String username) async {
    if (username.isEmpty) return false;
    return _runMutation(() async {
      await _service.deletePostgresqlUser(item, username: username);
      _state = DatabaseUsersState(
        context: _state.context,
        users: _state.users,
        pgUsers: await _service.listPostgresqlUsers(item),
      );
    });
  }

  Future<bool> grantPostgresqlUser({
    required String name,
    required String username,
  }) async {
    if (name.isEmpty || username.isEmpty) return false;
    return _runMutation(() async {
      await _service.grantPostgresqlUser(
        item,
        name: name,
        username: username,
      );
      _state = DatabaseUsersState(
        context: _state.context,
        users: _state.users,
        pgUsers: await _service.listPostgresqlUsers(item),
      );
    });
  }

  Future<bool> revokePostgresqlUser({
    required String name,
    required String username,
  }) async {
    if (name.isEmpty || username.isEmpty) return false;
    return _runMutation(() async {
      await _service.revokePostgresqlUser(
        item,
        name: name,
        username: username,
      );
      _state = DatabaseUsersState(
        context: _state.context,
        users: _state.users,
        pgUsers: await _service.listPostgresqlUsers(item),
      );
    });
  }

  Future<bool> updatePrivileges({
    required bool superUser,
  }) async {
    final currentUsername = _state.context?.currentUsername;
    // Can't update privileges without a bound user; this is a no-op guard.
    if (currentUsername == null || currentUsername.isEmpty) {
      return false;
    }
    return _runMutation(() async {
      await _service.updatePrivileges(
        item,
        username: currentUsername,
        superUser: superUser,
      );
      _state = DatabaseUsersState(
        context: _state.context?.copyWith(superUser: superUser),
        users: _state.users,
        pgUsers: _state.pgUsers,
      );
      notifyListeners();
    });
  }

  Future<bool> _runMutation(Future<void> Function() action) async {
    _state = DatabaseUsersState(
      context: _state.context,
      users: _state.users,
      pgUsers: _state.pgUsers,
      isSubmitting: true,
    );
    notifyListeners();
    try {
      await action();
      return true;
    } catch (e) {
      _state = DatabaseUsersState(
        context: _state.context,
        users: _state.users,
        pgUsers: _state.pgUsers,
        error: ErrorMessageUtils.userFacingMessage(e),
      );
      notifyListeners();
      return false;
    } finally {
      if (_state.isSubmitting) {
        _state = DatabaseUsersState(
          context: _state.context,
          users: _state.users,
          pgUsers: _state.pgUsers,
        );
        notifyListeners();
      }
    }
  }
}
