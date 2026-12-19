import 'package:onepanel_client/data/models/database_models.dart';
import 'package:onepanel_client/data/repositories/database_user_repository.dart';
import 'package:onepanel_client/core/services/databases/database_support.dart';

class DatabaseUserContext {
  const DatabaseUserContext({
    required this.supportsBinding,
    required this.supportsPrivileges,
    this.currentUsername,
    this.superUser = false,
  });

  final bool supportsBinding;
  final bool supportsPrivileges;
  final String? currentUsername;
  final bool superUser;

  DatabaseUserContext copyWith({
    bool? supportsBinding,
    bool? supportsPrivileges,
    String? currentUsername,
    bool? superUser,
  }) {
    return DatabaseUserContext(
      supportsBinding: supportsBinding ?? this.supportsBinding,
      supportsPrivileges: supportsPrivileges ?? this.supportsPrivileges,
      currentUsername: currentUsername ?? this.currentUsername,
      superUser: superUser ?? this.superUser,
    );
  }
}

class DatabaseUserService {
  DatabaseUserService({DatabaseUserRepository? repository})
      : _repository = repository ?? DatabaseUserRepository();

  final DatabaseUserRepository _repository;

  Future<DatabaseUserContext> loadContext(DatabaseListItem item) async {
    return DatabaseUserContext(
      supportsBinding: databaseSupportsUserManagement(item.scope),
      supportsPrivileges: databaseSupportsPrivilegeManagement(item.scope),
      currentUsername: item.username,
    );
  }

  /// MySQL and PostgreSQL have fundamentally different user/permission models,
  /// so binding dispatches to separate repository methods per engine.
  Future<void> bindUser(
    DatabaseListItem item, {
    required String username,
    required String password,
    String permission = '%',
    bool superUser = false,
  }) async {
    if (item.scope == DatabaseScope.postgresql) {
      await _repository.bindPostgresqlUser(
        item,
        username: username,
        password: password,
        superUser: superUser,
      );
      return;
    }
    await _repository.createMysqlUser(
      item,
      username: username,
      password: password,
      host: permission,
    );
  }

  /// V2 新体系：MySQL 用户列表/删除/改密。
  Future<List<Map<String, dynamic>>> listMysqlUsers(DatabaseListItem item) {
    return _repository.searchMysqlUsers(item);
  }

  Future<void> deleteMysqlUser(
    DatabaseListItem item, {
    required String username,
    required String host,
  }) {
    return _repository.deleteMysqlUser(item, username: username, host: host);
  }

  Future<List<String>> checkMysqlUserPassword(
    DatabaseListItem item, {
    required String username,
    required String host,
    required String newHost,
  }) {
    return _repository.checkMysqlUserPassword(
      item,
      username: username,
      host: host,
      newHost: newHost,
    );
  }

  Future<void> changeMysqlUserPassword(
    DatabaseListItem item, {
    required String username,
    required String host,
    required String password,
  }) {
    return _repository.changeMysqlUserPassword(
      item,
      username: username,
      host: host,
      password: password,
    );
  }

  Future<void> updatePrivileges(
    DatabaseListItem item, {
    required String username,
    required bool superUser,
  }) {
    return _repository.updatePostgresqlPrivileges(
      item,
      username: username,
      superUser: superUser,
    );
  }

  Future<List<PostgresqlUser>> listPostgresqlUsers(DatabaseListItem item) {
    return _repository.searchPostgresqlUsers(item);
  }

  Future<void> createPostgresqlUser(
    DatabaseListItem item, {
    required String username,
    required String password,
    String description = '',
    bool superUser = false,
  }) {
    return _repository.createPostgresqlUser(
      item,
      username: username,
      password: password,
      description: description,
      superUser: superUser,
    );
  }

  Future<void> updatePostgresqlUser(
    DatabaseListItem item, {
    required String username,
    String description = '',
    required bool superUser,
  }) {
    return _repository.updatePostgresqlUser(
      item,
      username: username,
      description: description,
      superUser: superUser,
    );
  }

  Future<List<String>> checkPostgresqlUserPassword(
    DatabaseListItem item, {
    required String username,
  }) {
    return _repository.checkPostgresqlUserPassword(item, username: username);
  }

  Future<void> changePostgresqlUserPassword(
    DatabaseListItem item, {
    required String username,
    required String password,
  }) {
    return _repository.changePostgresqlUserPassword(
      item,
      username: username,
      password: password,
    );
  }

  Future<void> savePostgresqlUserPassword(
    DatabaseListItem item, {
    required String username,
    required String password,
  }) {
    return _repository.savePostgresqlUserPassword(
      item,
      username: username,
      password: password,
    );
  }

  Future<void> deletePostgresqlUser(
    DatabaseListItem item, {
    required String username,
  }) {
    return _repository.deletePostgresqlUser(item, username: username);
  }

  Future<void> grantPostgresqlUser(
    DatabaseListItem item, {
    required String name,
    required String username,
  }) {
    return _repository.grantPostgresqlUser(
      item,
      name: name,
      username: username,
    );
  }

  Future<void> revokePostgresqlUser(
    DatabaseListItem item, {
    required String name,
    required String username,
  }) {
    return _repository.revokePostgresqlUser(
      item,
      name: name,
      username: username,
    );
  }
}
