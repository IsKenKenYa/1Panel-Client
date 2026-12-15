part of 'database_repository.dart';

extension DatabaseRepositoryRedisPart on DatabaseRepository {
  Future<Map<String, dynamic>> loadRedisPersistenceConf({
    required String type,
    required String name,
  }) async {
    final api = await _getApi();
    return (await api.loadRedisPersistenceConf(type: type, name: name)).data ?? {};
  }

  Future<void> updateRedisPersistenceConf(Map<String, dynamic> request) async {
    final api = await _getApi();
    await api.updateRedisPersistenceConf(request);
    await _invalidate();
  }

  Future<Map<String, dynamic>> loadRedisConf({
    required String type,
    required String name,
  }) async {
    final api = await _getApi();
    return (await api.loadRedisConf(type: type, name: name)).data ?? {};
  }

  Future<Map<String, dynamic>> loadRedisStatus({
    required String type,
    required String name,
  }) async {
    final api = await _getApi();
    return (await api.loadRedisStatus(type: type, name: name)).data ?? {};
  }

  /// 修改 Redis 密码。上游前端先把密码 base64 编码，再以 `value` 键提交。
  Future<void> changeRedisPassword(String database, String password) async {
    final api = await _getApi();
    await api.changeRedisPassword(<String, dynamic>{
      'database': database,
      'value': base64Encode(utf8.encode(password)),
    });
  }

  Future<bool> checkRedisCliAvailable() async {
    final api = await _getApi();
    return (await api.checkRedisCli()).data ?? false;
  }

  Future<void> installRedisCli() async {
    final api = await _getApi();
    await api.installRedisCli();
  }

  Future<void> updateRedisConfig({
    required String database,
    required Map<String, dynamic> payload,
  }) async {
    final api = await _getApi();
    await api.updateRedisConf({
      'database': database,
      ...payload,
    });
  }

  Future<void> updateRedisPersistence({
    required String database,
    required Map<String, dynamic> payload,
  }) async {
    final api = await _getApi();
    await api.updateRedisPersistenceConf({
      'database': database,
      ...payload,
    });
  }
}
