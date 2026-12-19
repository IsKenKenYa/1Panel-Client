import 'package:flutter/services.dart';

import '../../data/models/ai/agent_account_model_pool_models.dart';
import '../../data/models/ai_models.dart';
import '../../data/models/database_models.dart';
import '../../data/models/host_network_models.dart';
import '../../data/models/website_models.dart';
import '../../data/repositories/agents_repository.dart';
import '../../data/repositories/ai_repository.dart';
import '../../data/repositories/app_repository.dart';
import '../../data/repositories/cronjob_repository.dart';
import '../../data/repositories/database_user_repository.dart';
import '../../data/repositories/files_repository.dart';
import '../../data/repositories/host_asset_repository.dart';
import '../../data/repositories/host_network_repository.dart';
import '../../data/repositories/website_repository.dart';
import '../network/network_exceptions.dart';
import '../services/logger/logger_service.dart';
import 'write/write_channel_support.dart';

/// 1Panel v2.6.1 统一原生通道分发器（32 个方法）。
///
/// 全部通过 `lib/data/repositories/` 仓库层调用真实 V2 API，零直接取用
/// `ApiClientManager`，零 `lib/features/` 依赖。
class NativeV261Handlers {
  NativeV261Handlers._();

  static const Set<String> methods = <String>{
    // 主机网络（7）
    'getHostNetworkOverview',
    'addHostNetworkAddress',
    'deleteHostNetworkAddress',
    'addHostNetworkRoute',
    'deleteHostNetworkRoute',
    'checkHostNetworkRoute',
    'batchCheckHostNetworkRoutes',
    // PostgreSQL 用户与授权 + MySQL 密码检测（10）
    'getPostgresqlUsers',
    'createPostgresqlUser',
    'updatePostgresqlUser',
    'deletePostgresqlUser',
    'checkPostgresqlUserPassword',
    'updatePostgresqlUserPassword',
    'savePostgresqlUserPassword',
    'grantPostgresqlUser',
    'revokePostgresqlUser',
    'checkMysqlUserPassword',
    // 网站 DNS 记录 + 收藏/排序/批量切 PHP（8）
    'getWebsiteDnsZones',
    'getWebsiteDnsRecords',
    'createWebsiteDnsRecord',
    'updateWebsiteDnsRecord',
    'deleteWebsiteDnsRecord',
    'toggleWebsiteFavorite',
    'updateWebsiteSort',
    'batchUpdateWebsitePhpVersion',
    // AI / 主机 / 计划任务 / 应用 / 文件（7）
    'updateAiAccountModels',
    'updateOllamaModelDescription',
    'getHostUsers',
    'getDiskPartitionDependencies',
    'getCronjobCapabilities',
    'syncAppStore',
    'resolveFileShareTarget',
  };

  static bool handles(String method) => methods.contains(method);

  static Future<dynamic> dispatch(String method, dynamic arguments) {
    final args = _asMap(arguments);
    switch (method) {
      // 主机网络（7）
      case 'getHostNetworkOverview':
        return _runRead(method, () async {
          final overview = await HostNetworkRepository().getOverview();
          return overview.toJson();
        });
      case 'addHostNetworkAddress':
        return _runWrite(method, () async {
          await HostNetworkRepository().addAddress(_parseAddressChange(args));
          return writeOk();
        });
      case 'deleteHostNetworkAddress':
        return _runWrite(method, () async {
          await HostNetworkRepository().deleteAddress(_parseAddressChange(args));
          return writeOk();
        });
      case 'addHostNetworkRoute':
        return _runWrite(method, () async {
          await HostNetworkRepository().addRoute(_parseRouteChange(args));
          return writeOk();
        });
      case 'deleteHostNetworkRoute':
        return _runWrite(method, () async {
          await HostNetworkRepository().deleteRoute(_parseRouteChange(args));
          return writeOk();
        });
      case 'checkHostNetworkRoute':
        return _runWrite(method, () async {
          final check = await HostNetworkRepository().checkRoute(
            _parseRoute(args),
          );
          return <String, dynamic>{'success': true, ...check.toJson()};
        });
      case 'batchCheckHostNetworkRoutes':
        return _runWrite(method, () async {
          final rawRoutes = args['routes'];
          if (rawRoutes is! List) {
            throw ArgumentError('routes must be a list');
          }
          final routes = rawRoutes
              .map((dynamic item) => _parseRoute(_requireMap(item, 'route')))
              .toList(growable: false);
          HostNetworkRouteBatchCheck(routes: routes).validate();
          final checks = await HostNetworkRepository().checkRoutesBatch(routes);
          return <String, dynamic>{
            'success': true,
            'items': checks
                .map((HostNetworkRouteCheck item) => item.toJson())
                .toList(growable: false),
          };
        });

      // PostgreSQL 用户与授权 + MySQL 密码检测（10）
      case 'getPostgresqlUsers':
        return _runRead(method, () async {
          final database = _requireString(args, 'database');
          final users = await DatabaseUserRepository().searchPostgresqlUsers(
            _databaseItem(database, DatabaseScope.postgresql),
          );
          return users
              .map((PostgresqlUser user) => user.toJson())
              .toList(growable: false);
        });
      case 'createPostgresqlUser':
        return _runWrite(method, () async {
          final database = _requireString(args, 'database');
          final username = _requireString(args, 'username');
          final password = _requireRawString(args, 'password');
          await DatabaseUserRepository().createPostgresqlUser(
            _databaseItem(database, DatabaseScope.postgresql),
            username: username,
            password: password,
            description: _optionalString(args, 'description'),
            superUser: args['superUser'] as bool? ?? false,
          );
          return writeOk();
        });
      case 'updatePostgresqlUser':
        return _runWrite(method, () async {
          final database = _requireString(args, 'database');
          final username = _requireString(args, 'username');
          await DatabaseUserRepository().updatePostgresqlUser(
            _databaseItem(database, DatabaseScope.postgresql),
            username: username,
            description: _optionalString(args, 'description'),
            superUser: args['superUser'] as bool? ?? false,
          );
          return writeOk();
        });
      case 'deletePostgresqlUser':
        return _runWrite(method, () async {
          final database = _requireString(args, 'database');
          final username = _requireString(args, 'username');
          await DatabaseUserRepository().deletePostgresqlUser(
            _databaseItem(database, DatabaseScope.postgresql),
            username: username,
          );
          return writeOk();
        });
      case 'checkPostgresqlUserPassword':
        return _runWrite(method, () async {
          final database = _requireString(args, 'database');
          final username = _requireString(args, 'username');
          final users =
              await DatabaseUserRepository().checkPostgresqlUserPassword(
            _databaseItem(database, DatabaseScope.postgresql),
            username: username,
          );
          return <String, dynamic>{'success': true, 'users': users};
        });
      case 'updatePostgresqlUserPassword':
        return _runWrite(method, () async {
          final database = _requireString(args, 'database');
          final username = _requireString(args, 'username');
          final password = _requireRawString(args, 'password');
          await DatabaseUserRepository().changePostgresqlUserPassword(
            _databaseItem(database, DatabaseScope.postgresql),
            username: username,
            password: password,
          );
          return writeOk();
        });
      case 'savePostgresqlUserPassword':
        return _runWrite(method, () async {
          final database = _requireString(args, 'database');
          final username = _requireString(args, 'username');
          final password = _requireRawString(args, 'password');
          await DatabaseUserRepository().savePostgresqlUserPassword(
            _databaseItem(database, DatabaseScope.postgresql),
            username: username,
            password: password,
          );
          return writeOk();
        });
      case 'grantPostgresqlUser':
        return _runWrite(method, () async {
          final request = _parsePostgresqlGrant(args);
          await DatabaseUserRepository().grantPostgresqlUser(
            _databaseItem(request.database, DatabaseScope.postgresql),
            name: request.name,
            username: request.username,
          );
          return writeOk();
        });
      case 'revokePostgresqlUser':
        return _runWrite(method, () async {
          final request = _parsePostgresqlGrant(args);
          await DatabaseUserRepository().revokePostgresqlUser(
            _databaseItem(request.database, DatabaseScope.postgresql),
            name: request.name,
            username: request.username,
          );
          return writeOk();
        });
      case 'checkMysqlUserPassword':
        return _runWrite(method, () async {
          final database = _requireString(args, 'database');
          final username = _requireString(args, 'username');
          final host = _requireString(args, 'host');
          final newHost = _requireString(args, 'newHost');
          final users = await DatabaseUserRepository().checkMysqlUserPassword(
            _databaseItem(database, DatabaseScope.mysql),
            username: username,
            host: host,
            newHost: newHost,
          );
          return <String, dynamic>{'success': true, 'users': users};
        });

      // 网站 DNS 记录 + 收藏/排序/批量切 PHP（8）
      case 'getWebsiteDnsZones':
        return _runRead(method, () async {
          final accountId = _requirePositiveInt(args, 'accountId');
          final zones = await WebsiteRepository().listDnsZones(accountId);
          return zones
              .map((DnsZone zone) => zone.toJson())
              .toList(growable: false);
        });
      case 'getWebsiteDnsRecords':
        return _runRead(method, () async {
          final records = await WebsiteRepository().listDnsRecords(
            accountId: _requirePositiveInt(args, 'accountId'),
            zoneId: _requireString(args, 'zoneId'),
            zoneName: _requireString(args, 'zoneName'),
          );
          return records
              .map((DnsRecord record) => record.toJson())
              .toList(growable: false);
        });
      case 'createWebsiteDnsRecord':
        return _runWrite(method, () async {
          await WebsiteRepository().createDnsRecord(
            _parseDnsRecordOperate(args, requireId: false),
          );
          return writeOk();
        });
      case 'updateWebsiteDnsRecord':
        return _runWrite(method, () async {
          await WebsiteRepository().updateDnsRecord(
            _parseDnsRecordOperate(args, requireId: true),
          );
          return writeOk();
        });
      case 'deleteWebsiteDnsRecord':
        return _runWrite(method, () async {
          final request = DnsRecordDelete(
            accountId: _requirePositiveInt(args, 'accountId'),
            zoneId: _requireString(args, 'zoneId'),
            zoneName: _requireString(args, 'zoneName'),
            id: _requireString(args, 'id'),
            name: _nullableString(args, 'name'),
            type: _nullableString(args, 'type'),
          );
          await WebsiteRepository().deleteDnsRecord(request);
          return writeOk();
        });
      case 'toggleWebsiteFavorite':
        return _runWrite(method, () async {
          final id = _requirePositiveInt(args, 'id');
          final rawFavorite = args['favorite'];
          if (rawFavorite is! bool) {
            throw ArgumentError('favorite must be a boolean');
          }
          await WebsiteRepository().updateWebsiteFavorite(
            id: id,
            favorite: rawFavorite,
          );
          return writeOk();
        });
      case 'updateWebsiteSort':
        return _runWrite(method, () async {
          await WebsiteRepository().updateWebsiteSort(
            _requireIntList(args, 'ids'),
          );
          return writeOk();
        });
      case 'batchUpdateWebsitePhpVersion':
        return _runWrite(method, () async {
          final results = await WebsiteRepository().batchChangePhpVersion(
            ids: _requireIntList(args, 'ids'),
            runtimeId: _requireNonNegativeInt(args, 'runtimeID'),
            createIndexFile: args['createIndexFile'] as bool? ?? false,
          );
          return <String, dynamic>{
            'success': true,
            'results': results
                .map(
                  (WebsiteBatchPhpVersionResult item) => <String, dynamic>{
                    'id': item.id,
                    'domain': item.domain,
                    'status': item.status,
                    'message': item.message,
                  },
                )
                .toList(growable: false),
          };
        });

      // AI / 主机 / 计划任务 / 应用 / 文件（7）
      case 'updateAiAccountModels':
        return _runWrite(method, () async {
          final accountId = _requirePositiveInt(args, 'accountId');
          final rawModels = args['models'];
          if (rawModels is! List || rawModels.isEmpty) {
            throw ArgumentError('models must be a non-empty list');
          }
          final models = rawModels
              .map(
                (dynamic item) =>
                    AgentAccountModel.fromJson(_requireMap(item, 'model')),
              )
              .toList(growable: false);
          await AgentsRepository().updateAgentAccountModels(
            AgentAccountModelUpdateReq(
              accountId: accountId,
              models: models,
              verifyModel: _optionalString(args, 'verifyModel'),
            ),
          );
          return writeOk();
        });
      case 'updateOllamaModelDescription':
        return _runWrite(method, () async {
          final id = _requirePositiveInt(args, 'id');
          final rawDescription = args['description'];
          if (rawDescription is! String) {
            throw ArgumentError('description must be a string');
          }
          if (rawDescription.length > 256) {
            throw ArgumentError('description must be at most 256 characters');
          }
          await AIRepository().updateOllamaModelDescription(
            OllamaModelDescriptionUpdateReq(
              id: id,
              description: rawDescription,
            ),
          );
          return writeOk();
        });
      case 'getHostUsers':
        return _runRead(method, () async {
          return await HostAssetRepository().listHostUsers();
        });
      case 'getDiskPartitionDependencies':
        return _runRead(method, () async {
          final installed =
              await HostAssetRepository().hasPartitionDependencies();
          return <String, dynamic>{'installed': installed};
        });
      case 'getCronjobCapabilities':
        return _runRead(method, () async {
          final capabilities = await CronjobRepository().getCapabilities();
          return capabilities.toJson();
        });
      case 'syncAppStore':
        return _runWrite(method, () async {
          await AppRepository().syncAppStore(
            taskID: _nullableString(args, 'taskID'),
          );
          return writeOk();
        });
      case 'resolveFileShareTarget':
        return _runWrite(method, () async {
          final path = _requireString(args, 'path');
          final targetPath = await FilesRepository().resolveShareTarget(path);
          return <String, dynamic>{
            'success': true,
            'targetPath': targetPath,
          };
        });

      default:
        throw MissingPluginException('No implementation found for method $method');
    }
  }

  static Future<dynamic> _runRead(
    String method,
    Future<dynamic> Function() action,
  ) async {
    try {
      return await action();
    } catch (e) {
      appLogger.eWithPackage('core.channel', '$method failed: $e');
      throw PlatformException(
        code: _errorCode(e),
        message: e.toString(),
      );
    }
  }

  static Future<Map<String, dynamic>> _runWrite(
    String method,
    Future<Map<String, dynamic>> Function() action,
  ) async {
    try {
      return await action();
    } catch (e) {
      appLogger.eWithPackage('core.channel', '$method failed: $e');
      return writeError(e);
    }
  }

  static String _errorCode(Object error) {
    if (error is ArgumentError) return 'INVALID_ARGUMENT';
    if (error is NoServerConfiguredException) return 'NO_SERVER';
    if (error is NetworkException) {
      final status = error.statusCode;
      return status == null ? 'NETWORK_ERROR' : 'HTTP_$status';
    }
    return 'CHANNEL_ERROR';
  }

  static DatabaseListItem _databaseItem(String database, DatabaseScope scope) {
    return DatabaseListItem(
      scope: scope,
      name: database,
      database: database,
      targetDatabase: database,
      engine: scope == DatabaseScope.postgresql ? 'postgresql' : 'mysql',
      source: 'local',
    );
  }

  static Map<String, dynamic> _asMap(dynamic arguments) {
    if (arguments is Map<String, dynamic>) return arguments;
    if (arguments is Map) return Map<String, dynamic>.from(arguments);
    return const <String, dynamic>{};
  }

  static Map<String, dynamic> _requireMap(dynamic value, String field) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    throw ArgumentError('$field must be a map');
  }

  static String _requireString(Map<String, dynamic> args, String key) {
    final value = args[key];
    if (value is! String || value.trim().isEmpty) {
      throw ArgumentError('$key is required');
    }
    return value.trim();
  }

  static String _requireRawString(Map<String, dynamic> args, String key) {
    final value = args[key];
    if (value is! String || value.isEmpty) {
      throw ArgumentError('$key is required');
    }
    return value;
  }

  static String _optionalString(Map<String, dynamic> args, String key) {
    final value = args[key];
    return value is String ? value : '';
  }

  static String? _nullableString(Map<String, dynamic> args, String key) {
    final value = args[key];
    if (value is! String) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  static int _requirePositiveInt(Map<String, dynamic> args, String key) {
    final parsed = _parseInt(args[key]);
    if (parsed == null || parsed <= 0) {
      throw ArgumentError('$key must be a positive integer');
    }
    return parsed;
  }

  static int _requireNonNegativeInt(Map<String, dynamic> args, String key) {
    final parsed = _parseInt(args[key]);
    if (parsed == null || parsed < 0) {
      throw ArgumentError('$key must be a non-negative integer');
    }
    return parsed;
  }

  static int? _optionalInt(Map<String, dynamic> args, String key) {
    if (!args.containsKey(key) || args[key] == null) return null;
    final parsed = _parseInt(args[key]);
    if (parsed == null) {
      throw ArgumentError('$key must be an integer');
    }
    return parsed;
  }

  static int? _parseInt(dynamic value) {
    if (value is int) return value;
    if (value is String) return int.tryParse(value.trim());
    return null;
  }

  static List<int> _requireIntList(Map<String, dynamic> args, String key) {
    final raw = args[key];
    if (raw is! List || raw.isEmpty) {
      throw ArgumentError('$key must be a non-empty list');
    }
    final result = <int>[];
    for (final item in raw) {
      final parsed = _parseInt(item);
      if (parsed == null || parsed <= 0) {
        throw ArgumentError('$key must contain positive integers');
      }
      result.add(parsed);
    }
    return result;
  }

  static HostNetworkAddressChange _parseAddressChange(
    Map<String, dynamic> args,
  ) {
    final request = HostNetworkAddressChange(
      interfaceName: _requireString(args, 'interface'),
      address: _requireString(args, 'address'),
      previousAddress: _optionalString(args, 'previousAddress'),
      confirmation: _requireString(args, 'confirmation'),
    );
    request.validate();
    return request;
  }

  static HostNetworkRoute _parseRoute(
    Map<String, dynamic> args, {
    String? fieldName,
  }) {
    final raw = fieldName != null ? args[fieldName] : args;
    final map = _requireMap(raw, fieldName ?? 'route');
    final route = HostNetworkRoute.fromJson(map);
    route.validate();
    return route;
  }

  static HostNetworkRouteChange _parseRouteChange(Map<String, dynamic> args) {
    final route = _parseRoute(args, fieldName: 'route');
    final rawPrevious = args['previous'];
    final previous = rawPrevious == null
        ? null
        : HostNetworkRoute.fromJson(_requireMap(rawPrevious, 'previous'));
    final request = HostNetworkRouteChange(
      route: route,
      previous: previous,
      confirmation: _requireString(args, 'confirmation'),
    );
    request.validate();
    return request;
  }

  static PostgresqlUserGrantRequest _parsePostgresqlGrant(
    Map<String, dynamic> args,
  ) {
    return PostgresqlUserGrantRequest(
      database: _requireString(args, 'database'),
      name: _requireString(args, 'name'),
      username: _requireString(args, 'username'),
    );
  }

  static DnsRecordOperate _parseDnsRecordOperate(
    Map<String, dynamic> args, {
    required bool requireId,
  }) {
    return DnsRecordOperate(
      accountId: _requirePositiveInt(args, 'accountId'),
      zoneId: _requireString(args, 'zoneId'),
      zoneName: _requireString(args, 'zoneName'),
      id: requireId ? _requireString(args, 'id') : _nullableString(args, 'id'),
      name: _optionalString(args, 'name'),
      type: _requireString(args, 'type'),
      value: _requireString(args, 'value'),
      ttl: _optionalInt(args, 'ttl'),
      priority: _optionalInt(args, 'priority'),
      proxied: args['proxied'] as bool? ?? false,
      remark: _optionalString(args, 'remark'),
    );
  }
}
