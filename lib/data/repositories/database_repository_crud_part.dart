part of 'database_repository.dart';

extension DatabaseRepositoryCrudPart on DatabaseRepository {
  Future<void> submitForm(DatabaseFormInput input) async {
    final api = await _getApi();
    if (input.scope == DatabaseScope.remote) {
      final payload = <String, dynamic>{
        if (input.id != null) 'id': input.id,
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
      };
      if (input.id == null) {
        await api.createRemoteDatabase(payload);
      } else {
        await api.updateRemoteDatabase(payload);
      }
      await _invalidate();
      return;
    }

    final payload = <String, dynamic>{
      'name': input.name,
      'from': input.source,
      'database': input.targetDatabase,
      'format': input.format,
      'username': input.username,
      // API requires base64-encoded password for local database creation
      'password': input.password == null
          ? null
          : base64Encode(utf8.encode(input.password!)),
      'description': input.description,
    };
    switch (input.scope) {
      case DatabaseScope.mysql:
        await api.createMysqlDatabase({
          ...payload,
          'permission':
              input.permission == 'ip' ? input.permissionIps : input.permission,
        });
        break;
      case DatabaseScope.postgresql:
        await api.createPostgresqlDatabase({
          ...payload,
          'superUser': input.superUser ?? true,
        });
        break;
      case DatabaseScope.mongodb:
        await api.createMongodbDatabase({
          ...payload,
          'permission': input.permission,
        });
        break;
      case DatabaseScope.redis:
      case DatabaseScope.remote:
        return;
    }
    await _invalidate();
  }

  /// 删除数据库。请求体需要类型与库名，端点由 API 客户端按类型选择。
  Future<void> deleteDatabase(DatabaseListItem item) async {
    final id = item.id;
    if (id == null) {
      throw ArgumentError('删除数据库需要条目带有 id');
    }
    final api = await _getApi();
    await api.deleteDatabase(
      DatabaseDeleteRequest(
        id: id,
        type: item.engine,
        database: item.lookupName,
      ),
    );
    await _invalidate();
  }

  Future<void> updateDescription(
      DatabaseListItem item, String description) async {
    final api = await _getApi();
    final request = {'id': item.id!, 'description': description};
    if (item.scope == DatabaseScope.postgresql) {
      await api.updatePostgresqlDescription(request);
    } else if (item.scope == DatabaseScope.mongodb) {
      await api.updateMongodbDescription(request);
    } else {
      await api.updateMysqlDescription(request);
    }
    await _invalidate();
  }

  Future<void> changePassword(DatabaseListItem item, String password) async {
    final api = await _getApi();
    final encoded = base64Encode(utf8.encode(password));
    final payload = <String, dynamic>{
      if (item.id != null) 'id': item.id,
      'from': item.source,
      'type': item.engine,
      'database': item.lookupName,
      'value': encoded,
    };
    if (item.scope == DatabaseScope.postgresql) {
      await api.updatePostgresqlPassword(payload);
    } else if (item.scope == DatabaseScope.mongodb) {
      await api.changeMongodbPassword({
        'database': item.lookupName,
        'name': item.name,
        'password': encoded,
      });
    } else if (item.scope == DatabaseScope.redis) {
      await api.changeRedisPassword({
        'database': item.lookupName,
        'value': encoded,
      });
    } else {
      await api.updateMysqlPassword(payload);
    }
    await _invalidate();
  }

  /// 读取格式与排序规则选项（应用商店的数据库格式下拉也走这里）。
  Future<List<Map<String, dynamic>>> loadFormatCollations(
    String database,
  ) async {
    final api = await _getApi();
    final response = await api.loadFormatCollations(database);
    return response.data ?? const <Map<String, dynamic>>[];
  }

  /// 删除前检查依赖对象。按数据库类型走各自的检查端点，返回依赖项名称。
  ///
  /// 原生通道的删除流程也走这里，数据库删除的检查与执行只有一个实现。
  Future<List<String>> checkDeleteDatabase(DatabaseListItem item) async {
    final id = item.id;
    if (id == null) {
      throw ArgumentError('删除数据库需要条目带有 id');
    }
    final api = await _getApi();
    final request = <String, dynamic>{
      'id': id,
      'type': item.engine,
      'database': item.lookupName,
    };
    final raw = switch (item.scope) {
      DatabaseScope.mysql => (await api.deleteMysqlDatabaseCheck(request)).data,
      DatabaseScope.postgresql =>
        (await api.deletePostgresqlDatabaseCheck(request)).data,
      DatabaseScope.mongodb => (await api.deleteMongodbDatabaseCheck(request)).data,
      _ => const <Map<String, dynamic>>[],
    };
    return (raw ?? const <dynamic>[])
        .whereType<Map>()
        .map((entry) => '${entry['name'] ?? ''}')
        .where((name) => name.isNotEmpty)
        .toList(growable: false);
  }
}
