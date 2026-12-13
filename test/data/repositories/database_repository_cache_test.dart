import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/api/v2/database_v2.dart';
import 'package:onepanel_client/core/cache/read_query_cache.dart';
import 'package:onepanel_client/core/config/api_config.dart';
import 'package:onepanel_client/core/network/dio_client.dart';
import 'package:onepanel_client/data/models/common_models.dart';
import 'package:onepanel_client/data/models/database_models.dart';
import 'package:onepanel_client/data/models/database_option_models.dart';
import 'package:onepanel_client/data/repositories/database_repository.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _SandboxPathProvider extends PathProviderPlatform {
  _SandboxPathProvider(this.root);

  final String root;

  @override
  Future<String?> getApplicationSupportPath() async => root;
}

class _StubDatabaseV2Api extends DatabaseV2Api {
  _StubDatabaseV2Api() : super(DioClient(baseUrl: 'http://127.0.0.1'));

  int itemLoads = 0;
  int targetLoads = 0;
  int mysqlSearchLoads = 0;
  int baseInfoLoads = 0;
  int configFileLoads = 0;
  int mysqlStatusLoads = 0;
  int mysqlVariableLoads = 0;
  int remoteAccessLoads = 0;
  int collationLoads = 0;
  int redisPersistenceLoads = 0;
  int remoteInfoLoads = 0;
  int writes = 0;

  @override
  Future<Response<List<DatabaseItemOption>>> listDbItems(String type) async {
    itemLoads++;
    return _data<List<DatabaseItemOption>>(
      <DatabaseItemOption>[
        DatabaseItemOption(
          id: itemLoads,
          from: 'local',
          database: 'db-$itemLoads',
          name: 'opt-$itemLoads',
        ),
      ],
      '/databases/db/item/$type',
    );
  }

  @override
  Future<Response<List<Map<String, dynamic>>>> listDatabases(
    String type, {
    String? operateNode,
  }) async {
    targetLoads++;
    return _data<List<Map<String, dynamic>>>(
      <Map<String, dynamic>>[
        <String, dynamic>{
          'id': targetLoads,
          'name': 'mysql-main-$targetLoads',
          'type': 'mysql',
          'from': 'local',
          'database': 'mysql-main',
        },
      ],
      '/databases/db/list/$type',
    );
  }

  @override
  Future<Response<PageResult<Map<String, dynamic>>>> searchMysqlDatabases(
    DatabaseSearch request, {
    String? operateNode,
  }) async {
    mysqlSearchLoads++;
    return _data<PageResult<Map<String, dynamic>>>(
      PageResult<Map<String, dynamic>>(
        items: <Map<String, dynamic>>[
          <String, dynamic>{
            'id': mysqlSearchLoads,
            'name': 'db-$mysqlSearchLoads',
            'type': 'mysql',
            'mysqlName': 'mysql-main',
          },
        ],
        total: 1,
      ),
      '/databases/search',
    );
  }

  @override
  Future<Response<Map<String, dynamic>>> loadDatabaseBaseInfo({
    required String type,
    required String name,
  }) async {
    baseInfoLoads++;
    return _data<Map<String, dynamic>>(
      <String, dynamic>{'name': '$name-$baseInfoLoads'},
      '/databases/common/info',
    );
  }

  @override
  Future<Response<String>> loadDatabaseConfigFile({
    required String type,
    required String name,
  }) async {
    configFileLoads++;
    return _data<String>(
      'config-$configFileLoads',
      '/databases/common/load/file',
    );
  }

  @override
  Future<Response<Map<String, dynamic>>> loadMysqlStatus({
    required String type,
    required String name,
  }) async {
    mysqlStatusLoads++;
    return _data<Map<String, dynamic>>(
      <String, dynamic>{'status': 'running'},
      '/databases/mysql/status',
    );
  }

  @override
  Future<Response<Map<String, dynamic>>> loadMysqlVariables({
    required String type,
    required String name,
  }) async {
    mysqlVariableLoads++;
    return _data<Map<String, dynamic>>(
      <String, dynamic>{'max_connections': '$mysqlVariableLoads'},
      '/databases/mysql/variables',
    );
  }

  @override
  Future<Response<bool>> loadRemoteAccess({
    required String type,
    required String name,
  }) async {
    remoteAccessLoads++;
    return _data<bool>(true, '/databases/mysql/remote/access');
  }

  @override
  Future<Response<List<Map<String, dynamic>>>> loadFormatCollations(
    String database,
  ) async {
    collationLoads++;
    return _data<List<Map<String, dynamic>>>(
      <Map<String, dynamic>>[
        <String, dynamic>{'format': 'utf8mb4'},
      ],
      '/databases/common/format',
    );
  }

  @override
  Future<Response<Map<String, dynamic>>> loadRedisPersistenceConf({
    required String type,
    required String name,
  }) async {
    redisPersistenceLoads++;
    return _data<Map<String, dynamic>>(
      <String, dynamic>{'appendonly': '$redisPersistenceLoads'},
      '/databases/redis/persistence/conf',
    );
  }

  @override
  Future<Response<Map<String, dynamic>>> getRemoteDatabase(
    String name,
  ) async {
    remoteInfoLoads++;
    return _data<Map<String, dynamic>>(
      <String, dynamic>{'name': name},
      '/databases/db/$name',
    );
  }

  @override
  Future<Response<void>> createMysqlDatabase(
    Map<String, dynamic> request,
  ) async {
    writes++;
    return _void('/databases');
  }

  @override
  Future<Response<void>> deleteDatabase(DatabaseDeleteRequest request) async {
    writes++;
    return _void('/databases/del');
  }

  @override
  Future<Response<void>> updateMysqlDescription(
    Map<String, dynamic> request,
  ) async {
    writes++;
    return _void('/databases/description');
  }

  @override
  Future<Response<void>> updateMysqlPassword(
    Map<String, dynamic> request,
  ) async {
    writes++;
    return _void('/databases/password');
  }

  @override
  Future<Response<void>> createRemoteDatabase(
    Map<String, dynamic> request,
  ) async {
    writes++;
    return _void('/databases/db');
  }

  @override
  Future<Response<void>> updateRemoteDatabase(
    Map<String, dynamic> request,
  ) async {
    writes++;
    return _void('/databases/db/update');
  }

  @override
  Future<Response<void>> deleteRemoteDatabase(
    Map<String, dynamic> request,
  ) async {
    writes++;
    return _void('/databases/db/del');
  }

  @override
  Future<Response<void>> updateRedisPersistenceConf(
    Map<String, dynamic> request,
  ) async {
    writes++;
    return _void('/databases/redis/persistence/update');
  }

  Response<T> _data<T>(T data, String path) {
    return Response<T>(
      data: data,
      statusCode: 200,
      requestOptions: RequestOptions(path: path),
    );
  }

  Response<void> _void(String path) {
    return Response<void>(
      statusCode: 200,
      requestOptions: RequestOptions(path: path),
    );
  }
}

Future<void> _saveAndSelectServer(String id) async {
  await ApiConfigManager.saveConfig(
    ApiConfig(
      id: id,
      name: id,
      url: 'http://127.0.0.1',
      apiKey: 'api-key-$id',
    ),
  );
  await ApiConfigManager.setCurrentConfig(id);
}

const DatabaseListItem _mysqlItem = DatabaseListItem(
  scope: DatabaseScope.mysql,
  id: 1,
  name: 'db-1',
  engine: 'mysql',
  source: 'local',
  targetDatabase: 'mysql-main',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late DateTime now;
  late Directory sandbox;
  late PathProviderPlatform originalPathProvider;
  late ReadQueryCache cache;
  late _StubDatabaseV2Api api;
  late DatabaseRepository repository;
  var namespaceSequence = 0;

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    sandbox = Directory('.dart_tool/database_repository_cache_test');
    sandbox.createSync(recursive: true);
    originalPathProvider = PathProviderPlatform.instance;
    PathProviderPlatform.instance = _SandboxPathProvider(sandbox.path);
    ApiConfigManager.useStorageNamespace('database_cache_${namespaceSequence++}');
    now = DateTime(2026, 1, 1);
    cache = ReadQueryCache(clock: () => now, maxEntries: 16);
    api = _StubDatabaseV2Api();
    repository = DatabaseRepository(api: api, cache: cache);
  });

  tearDown(() {
    PathProviderPlatform.instance = originalPathProvider;
    ApiConfigManager.useStorageNamespace('');
    if (sandbox.existsSync()) {
      sandbox.deleteSync(recursive: true);
    }
  });

  test('命中缓存后不重复请求', () async {
    await repository.loadDatabaseItems('mysql');
    await repository.loadDatabaseItems('mysql');
    expect(api.itemLoads, 1);

    await repository.loadDatabaseTargets(DatabaseScope.mysql);
    await repository.loadDatabaseTargets(DatabaseScope.mysql);
    expect(api.targetLoads, 1);

    await repository.searchByScope(
      scope: DatabaseScope.mysql,
      targetDatabase: 'mysql-main',
      query: 'demo',
    );
    await repository.searchByScope(
      scope: DatabaseScope.mysql,
      targetDatabase: 'mysql-main',
      query: 'demo',
    );
    expect(api.mysqlSearchLoads, 1);
  });

  test('TTL 过期后重新请求', () async {
    await repository.loadDatabaseItems('mysql');
    expect(api.itemLoads, 1);
    now = now.add(ReadQueryTtl.metadata);
    await repository.loadDatabaseItems('mysql');
    expect(api.itemLoads, 2);

    await repository.loadDatabaseTargets(DatabaseScope.mysql);
    expect(api.targetLoads, 1);
    now = now.add(ReadQueryTtl.list);
    await repository.loadDatabaseTargets(DatabaseScope.mysql);
    expect(api.targetLoads, 2);

    await repository.searchByScope(
      scope: DatabaseScope.mysql,
      targetDatabase: 'mysql-main',
    );
    expect(api.mysqlSearchLoads, 1);
    now = now.add(ReadQueryTtl.list);
    await repository.searchByScope(
      scope: DatabaseScope.mysql,
      targetDatabase: 'mysql-main',
    );
    expect(api.mysqlSearchLoads, 2);
  });

  test('不同服务器的缓存键不共享', () async {
    await _saveAndSelectServer('server-a');
    await repository.searchByScope(
      scope: DatabaseScope.mysql,
      targetDatabase: 'mysql-main',
    );
    await repository.searchByScope(
      scope: DatabaseScope.mysql,
      targetDatabase: 'mysql-main',
    );
    expect(api.mysqlSearchLoads, 1);

    await _saveAndSelectServer('server-b');
    await repository.searchByScope(
      scope: DatabaseScope.mysql,
      targetDatabase: 'mysql-main',
    );
    expect(api.mysqlSearchLoads, 2);

    await repository.deleteDatabase(_mysqlItem);
    await repository.searchByScope(
      scope: DatabaseScope.mysql,
      targetDatabase: 'mysql-main',
    );
    expect(api.mysqlSearchLoads, 3);

    // server-b 的写操作不会失效 server-a 的缓存。
    await ApiConfigManager.setCurrentConfig('server-a');
    await repository.searchByScope(
      scope: DatabaseScope.mysql,
      targetDatabase: 'mysql-main',
    );
    expect(api.mysqlSearchLoads, 3);

    // 同一服务器重新保存会更换 revision，缓存键随之更换。
    await _saveAndSelectServer('server-a');
    await repository.searchByScope(
      scope: DatabaseScope.mysql,
      targetDatabase: 'mysql-main',
    );
    expect(api.mysqlSearchLoads, 4);
  });

  test('写操作成功后按前缀失效数据库缓存', () async {
    Future<void> readList() => repository.searchByScope(
          scope: DatabaseScope.mysql,
          targetDatabase: 'mysql-main',
        );
    Future<void> readTargets() =>
        repository.loadDatabaseTargets(DatabaseScope.mysql);

    await readList();
    await readTargets();
    expect(api.mysqlSearchLoads, 1);
    expect(api.targetLoads, 1);

    await repository.submitForm(
      const DatabaseFormInput(
        scope: DatabaseScope.mysql,
        name: 'new-db',
        engine: 'mysql',
        source: 'local',
        targetDatabase: 'mysql-main',
      ),
    );
    await readList();
    expect(api.mysqlSearchLoads, 2);

    await repository.deleteDatabase(_mysqlItem);
    await readList();
    expect(api.mysqlSearchLoads, 3);

    await repository.updateDescription(_mysqlItem, 'summary');
    await readList();
    expect(api.mysqlSearchLoads, 4);

    await repository.changePassword(_mysqlItem, 'secret');
    await readList();
    expect(api.mysqlSearchLoads, 5);

    await repository.createRemoteDatabase(<String, dynamic>{'name': 'remote'});
    await readTargets();
    expect(api.targetLoads, 2);

    await repository.updateRemoteDatabase(<String, dynamic>{'name': 'remote'});
    await readList();
    expect(api.mysqlSearchLoads, 6);

    await repository.unbindRemoteDatabase(1);
    await readList();
    expect(api.mysqlSearchLoads, 7);

    await repository.updateRedisPersistenceConf(<String, dynamic>{
      'database': 'redis-main',
      'appendonly': 'yes',
    });
    await readList();
    expect(api.mysqlSearchLoads, 8);

    expect(api.writes, 8);
  });

  test('forceRefresh 穿透缓存并留下新结果', () async {
    final first = await repository.searchByScope(
      scope: DatabaseScope.mysql,
      targetDatabase: 'mysql-main',
    );
    expect(api.mysqlSearchLoads, 1);
    final refreshed = await repository.searchByScope(
      scope: DatabaseScope.mysql,
      targetDatabase: 'mysql-main',
      forceRefresh: true,
    );
    expect(api.mysqlSearchLoads, 2);
    expect(identical(first, refreshed), isFalse);
    final cachedAgain = await repository.searchByScope(
      scope: DatabaseScope.mysql,
      targetDatabase: 'mysql-main',
    );
    expect(api.mysqlSearchLoads, 2);
    expect(identical(refreshed, cachedAgain), isTrue);

    await repository.loadDatabaseTargets(DatabaseScope.mysql);
    expect(api.targetLoads, 1);
    await repository.loadDatabaseTargets(
      DatabaseScope.mysql,
      forceRefresh: true,
    );
    expect(api.targetLoads, 2);
    await repository.loadDatabaseTargets(DatabaseScope.mysql);
    expect(api.targetLoads, 2);

    await repository.loadDatabaseItems('mysql');
    expect(api.itemLoads, 1);
    await repository.loadDatabaseItems('mysql', forceRefresh: true);
    expect(api.itemLoads, 2);
    await repository.loadDatabaseItems('mysql');
    expect(api.itemLoads, 2);
  });

  test('详情与配置读取不进入缓存', () async {
    await repository.loadBaseInfo(_mysqlItem);
    await repository.loadBaseInfo(_mysqlItem);
    expect(api.baseInfoLoads, 2);

    await repository.loadMysqlVariables(type: 'mysql', name: 'mysql-main');
    await repository.loadMysqlVariables(type: 'mysql', name: 'mysql-main');
    expect(api.mysqlVariableLoads, 2);

    await repository.loadRedisPersistenceConf(
      type: 'redis',
      name: 'redis-main',
    );
    await repository.loadRedisPersistenceConf(
      type: 'redis',
      name: 'redis-main',
    );
    expect(api.redisPersistenceLoads, 2);

    await repository.getRemoteDatabase('remote-db');
    await repository.getRemoteDatabase('remote-db');
    expect(api.remoteInfoLoads, 2);

    // 详情本身不入缓存，MySQL 实例列表回查命中缓存后只请求一次。
    final first = await repository.loadDetail(_mysqlItem);
    final second = await repository.loadDetail(_mysqlItem);
    expect(identical(first, second), isFalse);
    expect(api.targetLoads, 1);
    expect(api.configFileLoads, 2);
    expect(api.mysqlStatusLoads, 2);
    expect(api.mysqlVariableLoads, 4);
    expect(api.remoteAccessLoads, 2);
    expect(api.collationLoads, 2);

    await repository.loadDetail(_mysqlItem, forceRefresh: true);
    expect(api.targetLoads, 2);
  });
}
