import 'dart:convert';

import 'package:kenpanel_cache/read_query_cache.dart';
import 'package:onepanel_client/api/v2/database_v2.dart';
import 'package:onepanel_client/core/cache/read_query_scope.dart';
import 'package:onepanel_client/core/network/api_client_manager.dart';
import 'package:onepanel_client/data/models/database_models.dart';

class DatabaseUserRepository {
  DatabaseUserRepository({
    ApiClientManager? clientManager,
    ReadQueryCache? cache,
  })  : _clientManager = clientManager ?? ApiClientManager.instance,
        _cache = cache ?? ReadQueryCache.instance;

  final ApiClientManager _clientManager;
  final ReadQueryCache _cache;

  String _key(String serverKey, String resource) =>
      readQueryKey(serverKey, 'database_user', resource);

  Future<void> _invalidate() async {
    _cache.invalidatePrefix(_key(await readQueryServerKey(), ''));
  }

  Future<DatabaseV2Api> _getApi() => _clientManager.getDatabaseApi();

  /// V2 新体系：MySQL 用户创建走 /databases/users（旧 /databases/bind 已删除）。
  /// password 与前端 encodeBase64Fields 一致，需 base64 编码。
  Future<void> createMysqlUser(
    DatabaseListItem item, {
    required String username,
    required String password,
    String host = '%',
  }) async {
    final api = await _getApi();
    await api.createDatabaseUser(<String, dynamic>{
      'database': item.lookupName,
      'dbs': <String>[item.name],
      'username': username,
      'password': base64.encode(utf8.encode(password)),
      'host': host,
      'description': '',
    });
    await _invalidate();
  }

  Future<List<Map<String, dynamic>>> searchMysqlUsers(
    DatabaseListItem item,
  ) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<List<Map<String, dynamic>>>(
      key: _key(serverKey, 'mysql|${item.lookupName}'),
      ttl: ReadQueryTtl.list,
      load: () async {
        final api = await _getApi();
        final response = await api.searchDatabaseUsers(item.lookupName);
        return response.data ?? const <Map<String, dynamic>>[];
      },
    );
  }

  Future<void> deleteMysqlUser(
    DatabaseListItem item, {
    required String username,
    required String host,
  }) async {
    final api = await _getApi();
    await api.deleteDatabaseUser(<String, dynamic>{
      'database': item.lookupName,
      'username': username,
      'host': host,
    });
    await _invalidate();
  }

  Future<List<String>> checkMysqlUserPassword(
    DatabaseListItem item, {
    required String username,
    required String host,
    required String newHost,
  }) async {
    final api = await _getApi();
    final response = await api.checkDatabaseUserPassword(
      MysqlUserPasswordCheck(
        database: item.lookupName,
        username: username,
        host: host,
        newHost: newHost,
      ).toJson(),
    );
    return response.data ?? const <String>[];
  }

  Future<void> changeMysqlUserPassword(
    DatabaseListItem item, {
    required String username,
    required String host,
    required String password,
  }) async {
    final api = await _getApi();
    await api.saveDatabaseUserPassword(<String, dynamic>{
      'database': item.lookupName,
      'username': username,
      'host': host,
      'password': base64.encode(utf8.encode(password)),
    });
    await _invalidate();
  }

  Future<void> bindPostgresqlUser(
    DatabaseListItem item, {
    required String username,
    required String password,
    required bool superUser,
  }) async {
    final api = await _getApi();
    await api.bindPostgresqlUser({
      'name': item.name,
      'database': item.lookupName,
      'username': username,
      'password': password,
      'superUser': superUser,
    });
    await _invalidate();
  }

  Future<void> updatePostgresqlPrivileges(
    DatabaseListItem item, {
    required String username,
    required bool superUser,
  }) async {
    final api = await _getApi();
    await api.changePostgresqlPrivileges({
      'name': item.name,
      'database': item.lookupName,
      'username': username,
      'superUser': superUser,
    });
    await _invalidate();
  }

  Future<List<PostgresqlUser>> searchPostgresqlUsers(
    DatabaseListItem item,
  ) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<List<PostgresqlUser>>(
      key: _key(serverKey, 'pg|${item.lookupName}'),
      ttl: ReadQueryTtl.list,
      load: () async {
        final api = await _getApi();
        final response = await api.searchPostgresqlUsers(item.lookupName);
        final rows = response.data ?? const <Map<String, dynamic>>[];
        return rows.map(PostgresqlUser.fromJson).toList(growable: false);
      },
    );
  }

  Future<void> createPostgresqlUser(
    DatabaseListItem item, {
    required String username,
    required String password,
    String description = '',
    bool superUser = false,
  }) async {
    final api = await _getApi();
    await api.createPostgresqlUser(<String, dynamic>{
      'database': item.lookupName,
      'username': username,
      'password': base64.encode(utf8.encode(password)),
      'description': description,
      'superUser': superUser,
    });
    await _invalidate();
  }

  Future<void> updatePostgresqlUser(
    DatabaseListItem item, {
    required String username,
    String description = '',
    required bool superUser,
  }) async {
    final api = await _getApi();
    await api.updatePostgresqlUser(<String, dynamic>{
      'database': item.lookupName,
      'username': username,
      'description': description,
      'superUser': superUser,
    });
    await _invalidate();
  }

  Future<List<String>> checkPostgresqlUserPassword(
    DatabaseListItem item, {
    required String username,
  }) async {
    final api = await _getApi();
    final response = await api.checkPostgresqlUserPassword(<String, dynamic>{
      'database': item.lookupName,
      'username': username,
    });
    return response.data ?? const <String>[];
  }

  Future<void> changePostgresqlUserPassword(
    DatabaseListItem item, {
    required String username,
    required String password,
  }) async {
    final api = await _getApi();
    await api.changePostgresqlUserPassword(<String, dynamic>{
      'database': item.lookupName,
      'username': username,
      'password': base64.encode(utf8.encode(password)),
    });
    await _invalidate();
  }

  Future<void> savePostgresqlUserPassword(
    DatabaseListItem item, {
    required String username,
    required String password,
  }) async {
    final api = await _getApi();
    await api.savePostgresqlUserPassword(<String, dynamic>{
      'database': item.lookupName,
      'username': username,
      'password': base64.encode(utf8.encode(password)),
    });
    await _invalidate();
  }

  Future<void> deletePostgresqlUser(
    DatabaseListItem item, {
    required String username,
  }) async {
    final api = await _getApi();
    await api.deletePostgresqlUser(<String, dynamic>{
      'database': item.lookupName,
      'username': username,
    });
    await _invalidate();
  }

  Future<void> grantPostgresqlUser(
    DatabaseListItem item, {
    required String name,
    required String username,
  }) async {
    final api = await _getApi();
    await api.grantPostgresqlUser(
      PostgresqlUserGrantRequest(
        database: item.lookupName,
        name: name,
        username: username,
      ).toJson(),
    );
    await _invalidate();
  }

  Future<void> revokePostgresqlUser(
    DatabaseListItem item, {
    required String name,
    required String username,
  }) async {
    final api = await _getApi();
    await api.revokePostgresqlUser(
      PostgresqlUserGrantRequest(
        database: item.lookupName,
        name: name,
        username: username,
      ).toJson(),
    );
    await _invalidate();
  }
}
