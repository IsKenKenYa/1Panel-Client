import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:onepanel_client/data/models/paged_query.dart';

import 'package:onepanel_client/api/v2/database_v2.dart';
import 'package:onepanel_client/core/cache/read_query_cache.dart';
import 'package:onepanel_client/core/cache/read_query_scope.dart';
import 'package:onepanel_client/core/config/api_config.dart';
import 'package:onepanel_client/core/network/api_client_manager.dart';
import 'package:onepanel_client/data/models/common_models.dart';
import 'package:onepanel_client/data/models/database_models.dart';
import 'package:onepanel_client/data/models/database_option_models.dart';
import 'package:onepanel_client/data/repositories/page_result_fallbacks.dart';

class DatabaseRepository {
  DatabaseRepository({
    ApiClientManager? clientManager,
    ApiConfig? config,
    DatabaseV2Api? api,
    ReadQueryCache? cache,
  })  : _clientManager = clientManager ?? ApiClientManager.instance,
        _config = config,
        _api = api,
        _cache = cache ?? ReadQueryCache.instance;

  final ApiClientManager _clientManager;
  final ApiConfig? _config;
  final DatabaseV2Api? _api;
  final ReadQueryCache _cache;
  static const String _remoteDatabaseTypes =
      'mysql,mariadb,postgresql,mongodb,redis,redis-cluster';

  Future<DatabaseV2Api> _getApi() async {
    final api = _api;
    if (api != null) return api;
    final config = _config;
    if (config == null) return _clientManager.getDatabaseApi();
    return DatabaseV2Api(_clientManager.getClientForConfig(config));
  }

  String _key(String serverKey, String resource) =>
      readQueryKey(serverKey, 'databases', resource);

  Future<void> _invalidate() async {
    _cache.invalidatePrefix(_key(await readQueryServerKey(server: _config), ''));
  }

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

  Future<Map<String, dynamic>> loadMysqlStatus({
    required String type,
    required String name,
  }) async {
    final api = await _getApi();
    return (await api.loadMysqlStatus(type: type, name: name)).data ?? {};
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

  Future<List<DatabaseItemOption>> loadDatabaseItems(
    String type, {
    bool forceRefresh = false,
  }) async {
    final serverKey = await readQueryServerKey(server: _config);
    return _cache.run<List<DatabaseItemOption>>(
      key: _key(serverKey, 'items|$type'),
      ttl: ReadQueryTtl.metadata,
      forceRefresh: forceRefresh,
      load: () async {
        final api = await _getApi();
        final response = await api.listDbItems(type);
        return response.data ?? const <DatabaseItemOption>[];
      },
    );
  }

  Future<DatabaseBaseInfo> loadBaseInfo(DatabaseListItem item) async {
    final api = await _getApi();
    final response = await api.loadDatabaseBaseInfo(
      type: item.engine,
      name: item.lookupName,
    );
    return DatabaseBaseInfo.fromJson(
        response.data ?? const <String, dynamic>{});
  }

  Future<List<DatabaseListItem>> loadDatabaseTargets(
    DatabaseScope scope, {
    bool forceRefresh = false,
  }) async {
    final serverKey = await readQueryServerKey(server: _config);
    return _cache.run<List<DatabaseListItem>>(
      key: _key(serverKey, 'targets|${scope.value}'),
      ttl: ReadQueryTtl.list,
      forceRefresh: forceRefresh,
      load: () async {
        final api = await _getApi();
        final type = switch (scope) {
          DatabaseScope.mysql => 'mysql,mariadb',
          DatabaseScope.postgresql => 'postgresql',
          DatabaseScope.mongodb => 'mongodb',
          DatabaseScope.redis => 'redis,redis-cluster',
          DatabaseScope.remote => _remoteDatabaseTypes,
        };
        final response = await api.listDatabases(type);
        return response.data
                ?.map(
                    (item) => DatabaseListItem.fromDatabaseOption(item, scope))
                .toList(growable: false) ??
            const <DatabaseListItem>[];
      },
    );
  }

  Future<PageResult<DatabaseListItem>> searchByScope({
    required DatabaseScope scope,
    String? targetDatabase,
    String? query,
    int page = 1,
    int pageSize = PagedQuery.searchPageSize,
    bool forceRefresh = false,
  }) async {
    final serverKey = await readQueryServerKey(server: _config);
    final resource = 'search|${jsonEncode(<String, Object?>{
          'scope': scope.value,
          'targetDatabase': targetDatabase,
          'query': query,
          'page': page,
          'pageSize': pageSize,
        })}';
    return _cache.run<PageResult<DatabaseListItem>>(
      key: _key(serverKey, resource),
      ttl: ReadQueryTtl.list,
      forceRefresh: forceRefresh,
      load: () => _searchByScopePage(
        scope: scope,
        targetDatabase: targetDatabase,
        query: query,
        page: page,
        pageSize: pageSize,
      ),
    );
  }

  Future<PageResult<DatabaseListItem>> _searchByScopePage({
    required DatabaseScope scope,
    String? targetDatabase,
    String? query,
    int page = 1,
    int pageSize = PagedQuery.searchPageSize,
  }) async {
    final api = await _getApi();
    switch (scope) {
      case DatabaseScope.mysql:
        if (targetDatabase == null || targetDatabase.isEmpty) {
          return emptyPageResult<DatabaseListItem>();
        }
        final response = await api.searchMysqlDatabases(
          DatabaseSearch(
            info: query,
            database: targetDatabase,
            page: page,
            pageSize: pageSize,
          ),
        );
        return PageResult<DatabaseListItem>(
          items: response.data?.items
                  .map(DatabaseListItem.fromMysqlJson)
                  .toList(growable: false) ??
              const <DatabaseListItem>[],
          total: response.data?.total ?? 0,
          page: page,
          pageSize: pageSize,
        );
      case DatabaseScope.postgresql:
        if (targetDatabase == null || targetDatabase.isEmpty) {
          return emptyPageResult<DatabaseListItem>();
        }
        final response = await api.searchPostgresqlDatabases(
          DatabaseSearch(
            info: query,
            database: targetDatabase,
            page: page,
            pageSize: pageSize,
          ),
        );
        return PageResult<DatabaseListItem>(
          items: response.data?.items
                  .map(DatabaseListItem.fromPostgresqlJson)
                  .toList(growable: false) ??
              const <DatabaseListItem>[],
          total: response.data?.total ?? 0,
          page: page,
          pageSize: pageSize,
        );
      case DatabaseScope.redis:
        final response = await api.listDatabases('redis,redis-cluster');
        final items = response.data
                ?.map((item) => DatabaseListItem.fromDatabaseOption(
                      item,
                      DatabaseScope.redis,
                    ))
                .toList(growable: false) ??
            const <DatabaseListItem>[];
        return PageResult<DatabaseListItem>(
          items: items,
          total: items.length,
          page: 1,
          pageSize: items.length,
        );
      case DatabaseScope.mongodb:
        if (targetDatabase == null || targetDatabase.isEmpty) {
          return emptyPageResult<DatabaseListItem>();
        }
        final response = await api.searchMongodbDatabases(
          DatabaseSearch(
            info: query,
            database: targetDatabase,
            page: page,
            pageSize: pageSize,
          ),
        );
        return PageResult<DatabaseListItem>(
          items: response.data?.items
                  .map(DatabaseListItem.fromMongodbJson)
                  .toList(growable: false) ??
              const <DatabaseListItem>[],
          total: response.data?.total ?? 0,
          page: page,
          pageSize: pageSize,
        );
      case DatabaseScope.remote:
        final response = await api.searchDatabases(
          DatabaseSearch(
            type: _remoteDatabaseTypes,
            info: query,
            database: '',
            page: page,
            pageSize: pageSize,
          ),
        );
        return PageResult<DatabaseListItem>(
          items: response.data?.items
                  .where((item) => item.host?.isNotEmpty == true)
                  .map(DatabaseListItem.fromRemoteInfo)
                  .toList(growable: false) ??
              const <DatabaseListItem>[],
          total: response.data?.total ?? 0,
          page: page,
          pageSize: pageSize,
        );
    }
  }

  Future<DatabaseDetailData> loadDetail(
    DatabaseListItem item, {
    bool forceRefresh = false,
  }) async {
    final api = await _getApi();
    final lookupName = item.lookupName;
    // 数据库条目本身不带实例类型（mysql 与 mariadb 共用实例列表），
    // 详情接口与配置文件接口按实例类型寻址，需要先回查实例列表。
    final type = await _resolveInstanceType(item, forceRefresh: forceRefresh);
    final baseInfoResponse = await api.loadDatabaseBaseInfo(
      type: type,
      name: lookupName,
    );

    Map<String, dynamic>? status;
    Map<String, dynamic>? variables;
    Map<String, dynamic>? redisConf;
    Map<String, dynamic>? redisPersistence;
    bool? remoteAccess;
    String? rawConfigFile;
    List<Map<String, dynamic>> formatOptions = const <Map<String, dynamic>>[];

    if (item.scope == DatabaseScope.mysql) {
      rawConfigFile = (await api.loadDatabaseConfigFile(
        type: confFileType(type),
        name: lookupName,
      ))
          .data;
      status = (await api.loadMysqlStatus(type: type, name: lookupName)).data;
      variables =
          (await api.loadMysqlVariables(type: type, name: lookupName)).data;
      remoteAccess =
          (await api.loadRemoteAccess(type: type, name: lookupName)).data;
      formatOptions =
          (await api.loadFormatCollations(lookupName)).data ?? const [];
    } else if (item.scope == DatabaseScope.postgresql) {
      rawConfigFile = (await api.loadDatabaseConfigFile(
        type: confFileType(type),
        name: lookupName,
      ))
          .data;
    } else if (item.scope == DatabaseScope.redis) {
      status = (await api.loadRedisStatus(type: type, name: lookupName)).data;
      redisConf = (await api.loadRedisConf(type: type, name: lookupName)).data;
      redisPersistence =
          (await api.loadRedisPersistenceConf(type: type, name: lookupName))
              .data;
    } else if (item.scope == DatabaseScope.mongodb) {
      status = await api.loadMongodbStatus(type: type, name: lookupName);
    } else if (item.scope == DatabaseScope.remote) {
      final remoteInfo = await api.getRemoteDatabase(lookupName);
      status = remoteInfo.data;
    }

    return DatabaseDetailData(
      item: item,
      baseInfo: DatabaseBaseInfo.fromJson(baseInfoResponse.data ?? const {}),
      status: status,
      variables: variables,
      redisConfig: redisConf,
      redisPersistence: redisPersistence,
      remoteAccess: remoteAccess,
      rawConfigFile: rawConfigFile,
      formatOptions: formatOptions,
    );
  }

  /// 配置文件接口的 type 是文件类型（mysql-conf / mariadb-conf /
  /// postgresql-conf），由实例类型加后缀得到；直接传实例类型会返回 500。
  @visibleForTesting
  static String confFileType(String instanceType) => '$instanceType-conf';

  /// 数据库条目不带实例类型：mysql 与 mariadb 共用一个实例列表，
  /// 详情接口按实例 app key 寻址，需要回查实例列表取真实类型。
  Future<String> _resolveInstanceType(
    DatabaseListItem item, {
    bool forceRefresh = false,
  }) async {
    if (item.scope != DatabaseScope.mysql) {
      return item.engine;
    }
    final targets = await loadDatabaseTargets(
      DatabaseScope.mysql,
      forceRefresh: forceRefresh,
    );
    for (final target in targets) {
      if ((target.targetDatabase ?? target.database) == item.lookupName) {
        return target.engine;
      }
    }
    return item.engine;
  }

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
