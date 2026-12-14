part of 'database_repository.dart';

extension DatabaseRepositoryRemotePart on DatabaseRepository {
  Future<List<String>> checkRemoteDatabaseUnbind(int id) async {
    final api = await _getApi();
    final response = await api.deleteRemoteDatabaseCheck(id);
    return response.data!;
  }

  Future<List<Map<String, dynamic>>> searchMongodbDatabases(
    DatabaseSearch request,
  ) async {
    final api = await _getApi();
    return (await api.searchMongodbDatabases(request)).data?.items ?? [];
  }

  Future<List<Map<String, dynamic>>> searchPostgresqlDatabases(
    DatabaseSearch request,
  ) async {
    final api = await _getApi();
    return (await api.searchPostgresqlDatabases(request)).data?.items ?? [];
  }

  Future<Map<String, dynamic>> loadMysqlVariables({
    required String type,
    required String name,
  }) async {
    final api = await _getApi();
    return (await api.loadMysqlVariables(type: type, name: name)).data ?? {};
  }

  Future<Map<String, dynamic>> loadMysqlStatus({
    required String type,
    required String name,
  }) async {
    final api = await _getApi();
    return (await api.loadMysqlStatus(type: type, name: name)).data ?? {};
  }

  Future<bool> loadRemoteAccess({
    required String type,
    required String name,
  }) async {
    final api = await _getApi();
    return (await api.loadRemoteAccess(type: type, name: name)).data ?? false;
  }

  /// 保存数据库配置文件内容。
  Future<void> updateDatabaseConfigFile({
    required String type,
    required String database,
    required String file,
  }) async {
    final api = await _getApi();
    await api.updateDatabaseConfigFile(<String, dynamic>{
      'type': type,
      'database': database,
      'file': file,
    });
  }

  /// 更新 MySQL 运行变量；`variables` 为 `[{param, value}]` 列表。
  Future<void> updateMysqlVariables({
    required String type,
    required String database,
    required List<dynamic> variables,
  }) async {
    final api = await _getApi();
    await api.updateMysqlVariables(<String, dynamic>{
      'type': type,
      'database': database,
      'variables': variables,
    });
  }

  /// 修改远程访问范围；`id` 为空表示当前根用户。
  Future<void> updateMysqlAccess({
    int? id,
    required String from,
    required String type,
    required String database,
    required String value,
  }) async {
    final api = await _getApi();
    await api.updateMysqlAccess(<String, dynamic>{
      if (id != null) 'id': id,
      'from': from,
      'type': type,
      'database': database,
      'value': value,
    });
  }

  /// 数据库基础信息。原生通道按实例类型与实例名寻址，直接透传服务端结构。
  Future<Map<String, dynamic>> loadDatabaseBaseInfo({
    required String type,
    required String name,
  }) async {
    final api = await _getApi();
    return (await api.loadDatabaseBaseInfo(type: type, name: name)).data ?? {};
  }

  /// 数据库配置文件内容；`type` 是文件类型（mysql-conf 之类），由调用方给出。
  Future<String> loadDatabaseConfigFile({
    required String type,
    required String name,
  }) async {
    final api = await _getApi();
    return (await api.loadDatabaseConfigFile(type: type, name: name)).data ?? '';
  }

  Future<Map<String, dynamic>> getRemoteDatabase(String name) async {
    final api = await _getApi();
    return (await api.getRemoteDatabase(name)).data ?? {};
  }

  Future<bool> checkRemoteDatabase(Map<String, dynamic> request) async {
    final api = await _getApi();
    return (await api.checkRemoteDatabase(request)).data ?? false;
  }

  Future<void> createRemoteDatabase(Map<String, dynamic> request) async {
    final api = await _getApi();
    await api.createRemoteDatabase(request);
    await _invalidate();
  }

  Future<void> updateRemoteDatabase(Map<String, dynamic> request) async {
    final api = await _getApi();
    await api.updateRemoteDatabase(request);
    await _invalidate();
  }

  Future<void> unbindRemoteDatabase(int id) async {
    final api = await _getApi();
    await api.deleteRemoteDatabase({
      'id': id,
      'deleteBackup': false,
      'forceDelete': false,
    });
    await _invalidate();
  }

  Future<bool> testRemoteConnection(DatabaseFormInput input) async {
    final api = await _getApi();
    final response = await api.checkRemoteDatabase({
      'name': input.name,
      'type': input.engine,
      'version': input.engine,
      'from': 'remote',
      'address': input.address,
      'port': input.port,
      'username': input.username,
      'password': input.password,
      'description': input.description,
      'timeout': input.timeout ?? 30,
    });
    return response.data ?? false;
  }

  Future<void> loadFromRemote(DatabaseListItem item) async {
    final api = await _getApi();
    switch (item.scope) {
      case DatabaseScope.mysql:
        await api.loadMysqlDatabaseFromRemote({
          'from': item.source,
          'type': item.engine,
          'database': item.lookupName,
        });
        return;
      case DatabaseScope.postgresql:
        await api.loadPostgresqlDatabaseFromRemote(
          item.lookupName,
          from: item.source,
          type: item.engine,
        );
        return;
      case DatabaseScope.mongodb:
        await api.loadMongodbDatabaseFromRemote({
          'from': item.source,
          'type': item.engine,
          'database': item.lookupName,
        });
        return;
      case DatabaseScope.redis:
      case DatabaseScope.remote:
        throw UnsupportedError('Remote load is not supported for this scope.');
    }
  }
}
