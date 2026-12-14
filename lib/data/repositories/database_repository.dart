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

part 'database_repository_crud_part.dart';
part 'database_repository_redis_part.dart';
part 'database_repository_remote_part.dart';
part 'database_repository_users_part.dart';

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
}
