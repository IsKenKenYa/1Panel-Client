part of 'database_repository.dart';

extension DatabaseRepositoryUsersPart on DatabaseRepository {
  Future<List<String>> loadGrantedUsers(DatabaseListItem item) async {
    final api = await _getApi();
    final response = await api.searchDatabaseGrantSummary(<String, dynamic>{
      'database': item.database ?? item.engine,
      'dbs': <String>[item.lookupName],
    });
    final raw = response.data?[item.lookupName];
    if (raw is! List) {
      return const <String>[];
    }
    return raw
        .whereType<Map>()
        .map((entry) => '${entry['username'] ?? ''}')
        .where((name) => name.isNotEmpty)
        .toList(growable: false);
  }

  /// 数据库用户列表；`database` 为实例名。
  Future<List<Map<String, dynamic>>> searchDatabaseUsers(String database) async {
    final api = await _getApi();
    return (await api.searchDatabaseUsers(database)).data ??
        const <Map<String, dynamic>>[];
  }

  /// 数据库授权列表；`database` 为实例名。
  Future<List<Map<String, dynamic>>> searchDatabaseGrants(
      String database) async {
    final api = await _getApi();
    return (await api.searchDatabaseGrants(database)).data ??
        const <Map<String, dynamic>>[];
  }

  /// 创建数据库用户。password 与前端 encodeBase64Fields 一致，需 base64 编码。
  Future<void> createDatabaseUser({
    required String database,
    required String username,
    required String host,
    required String password,
    String description = '',
  }) async {
    final api = await _getApi();
    await api.createDatabaseUser(<String, dynamic>{
      'database': database,
      'username': username,
      'host': host,
      'password': base64Encode(utf8.encode(password)),
      'description': description,
    });
  }

  Future<void> deleteDatabaseUser({
    required String database,
    required String username,
    required String host,
  }) async {
    final api = await _getApi();
    await api.deleteDatabaseUser(<String, dynamic>{
      'database': database,
      'username': username,
      'host': host,
    });
  }

  /// 修改数据库用户的主机与描述。
  Future<void> updateDatabaseUser({
    required String database,
    required String username,
    required String host,
    required String newHost,
    required String description,
  }) async {
    final api = await _getApi();
    await api.updateDatabaseUser(<String, dynamic>{
      'database': database,
      'username': username,
      'host': host,
      'newHost': newHost,
      'description': description,
    });
  }

  /// 修改数据库用户密码。password 同样需要 base64 编码。
  Future<void> updateDatabaseUserPassword({
    required String database,
    required String username,
    required String host,
    required String password,
  }) async {
    final api = await _getApi();
    await api.updateDatabaseUserPassword(<String, dynamic>{
      'database': database,
      'username': username,
      'host': host,
      'password': base64Encode(utf8.encode(password)),
    });
  }

  Future<void> createDatabaseGrant({
    required String database,
    required String db,
    required String username,
    required String host,
  }) async {
    final api = await _getApi();
    await api.createDatabaseGrant(<String, dynamic>{
      'database': database,
      'db': db,
      'username': username,
      'host': host,
    });
  }

  Future<void> deleteDatabaseGrant({
    required String database,
    required String db,
    required String username,
    required String host,
  }) async {
    final api = await _getApi();
    await api.deleteDatabaseGrant(<String, dynamic>{
      'database': database,
      'db': db,
      'username': username,
      'host': host,
    });
  }

  Future<void> bindUser(
    DatabaseListItem item, {
    required String username,
    required String password,
  }) async {
    final api = await _getApi();
    if (item.scope == DatabaseScope.postgresql) {
      await api.bindPostgresqlUser({
        'name': item.name,
        'database': item.lookupName,
        'username': username,
        'password': password,
        'superUser': false,
      });
      return;
    }
    if (item.scope == DatabaseScope.mongodb) {
      await api.bindMongodbUser({
        'database': item.lookupName,
        'name': item.name,
        'username': username,
        'password': base64Encode(utf8.encode(password)),
      });
      return;
    }
    // V2 契约迁移：/databases/bind 已删除，MySQL 用户创建走 /databases/users。
    await api.createDatabaseUser(<String, dynamic>{
      'database': item.lookupName,
      'dbs': <String>[item.name],
      'username': username,
      'password': base64.encode(utf8.encode(password)),
      'host': '%',
      'description': '',
    });
  }

  Future<void> changeMongodbRootPassword(
    DatabaseListItem item,
    String password,
  ) async {
    final api = await _getApi();
    await api.changeMongodbRootPassword({
      'from': item.source,
      'type': item.engine,
      'database': item.lookupName,
      'value': base64Encode(utf8.encode(password)),
    });
  }

  Future<List<Map<String, dynamic>>> loadMongodbPrivileges(
      DatabaseListItem item) async {
    final username = item.username;
    if (username == null || username.isEmpty) return [];
    final api = await _getApi();
    final response = await api.loadMongodbPrivileges({
      'database': item.lookupName,
      'name': item.name,
      'username': username,
    });
    return [
      {'username': username, 'privileges': response.data},
    ];
  }

  Future<void> changeMongodbPrivileges(DatabaseListItem item, String role) async {
    final api = await _getApi();
    await api.changeMongodbPrivileges({
      'database': item.lookupName,
      'name': item.name,
      'username': item.username!,
      'permission': role,
    });
  }
}
