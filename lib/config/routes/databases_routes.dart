// 数据库管理相关路由。
import 'package:flutter/material.dart';
import 'package:onepanel_client/config/app_route_constants.dart';
import 'package:onepanel_client/config/app_router_pages.dart';
import 'package:onepanel_client/config/routes/route_entry_helpers.dart';
import 'package:onepanel_client/data/models/database_models.dart';
import 'package:onepanel_client/features/databases/databases_detail_page.dart';
import 'package:onepanel_client/features/databases/databases_form_page.dart';
import 'package:onepanel_client/features/databases/databases_page.dart';
import 'package:onepanel_client/features/databases/databases_redis_page.dart';
import 'package:onepanel_client/features/databases/databases_remote_page.dart';
import 'package:onepanel_client/features/databases/pages/database_backup_page.dart';
import 'package:onepanel_client/features/databases/pages/database_mongodb_page.dart';
import 'package:onepanel_client/features/databases/pages/database_mysql_variables_page.dart';
import 'package:onepanel_client/features/databases/pages/database_pg_privileges_page.dart';
import 'package:onepanel_client/features/databases/pages/database_redis_persistence_page.dart';
import 'package:onepanel_client/features/databases/pages/database_remote_config_page.dart';
import 'package:onepanel_client/features/databases/pages/database_slow_log_page.dart';
import 'package:onepanel_client/features/databases/pages/database_users_page.dart';
import 'package:onepanel_client/ui/routing/route_registry.dart';

Map<String, RouteEntry> buildDatabasesRouteEntries() {
  return <String, RouteEntry>{
    AppRoutes.databases: shellAwareModuleEntry(
      routeName: AppRoutes.databases,
      defaultBuilder: (_, __) => const DatabasesPage(),
    ),
    AppRoutes.databaseDetail: shellAwareModuleEntry(
      routeName: AppRoutes.databaseDetail,
      defaultBuilder: (_, settings) {
        final arg = settings.arguments;
        if (arg is DatabaseListItem) {
          return DatabaseDetailPage(item: arg);
        }
        return const NotFoundPage();
      },
    ),
    AppRoutes.databaseForm: shellAwareModuleEntry(
      routeName: AppRoutes.databaseForm,
      defaultBuilder: (_, settings) {
        final arg = settings.arguments;
        final scope = arg is Map<String, dynamic>
            ? readDatabaseScope(arg['scope'])
            : DatabaseScope.mysql;
        return DatabaseFormPage(initialScope: scope);
      },
    ),
    AppRoutes.databaseRemote: shellAwareModuleEntry(
      routeName: AppRoutes.databaseRemote,
      defaultBuilder: (_, __) => const DatabaseRemotePage(),
    ),
    AppRoutes.databaseRedisConfig: shellAwareModuleEntry(
      routeName: AppRoutes.databaseRedisConfig,
      defaultBuilder: (_, settings) {
        final arg = settings.arguments;
        if (arg is DatabaseListItem) {
          return DatabaseRedisPage(item: arg);
        }
        return const NotFoundPage();
      },
    ),
    AppRoutes.databaseBackups: shellAwareModuleEntry(
      routeName: AppRoutes.databaseBackups,
      defaultBuilder: (_, settings) {
        final arg = settings.arguments;
        if (arg is DatabaseListItem) {
          return DatabaseBackupPage(item: arg);
        }
        return const NotFoundPage();
      },
    ),
    AppRoutes.databaseUsers: shellAwareModuleEntry(
      routeName: AppRoutes.databaseUsers,
      defaultBuilder: (_, settings) {
        final arg = settings.arguments;
        if (arg is DatabaseListItem) {
          return DatabaseUsersPage(item: arg);
        }
        return const NotFoundPage();
      },
    ),
    AppRoutes.databaseMongodb: _databaseNameEntry(
      AppRoutes.databaseMongodb,
      (name) => DatabaseMongodbPage(databaseName: name),
    ),
    AppRoutes.databaseMysqlVariables: _databaseNameEntry(
      AppRoutes.databaseMysqlVariables,
      (name) => DatabaseMysqlVariablesPage(databaseName: name),
    ),
    AppRoutes.databasePgPrivileges: _databaseNameEntry(
      AppRoutes.databasePgPrivileges,
      (name) => DatabasePgPrivilegesPage(databaseName: name),
    ),
    AppRoutes.databaseRedisPersistence: _databaseNameEntry(
      AppRoutes.databaseRedisPersistence,
      (name) => DatabaseRedisPersistencePage(databaseName: name),
    ),
    AppRoutes.databaseSlowLog: _databaseNameEntry(
      AppRoutes.databaseSlowLog,
      (name) => DatabaseSlowLogPage(databaseName: name),
    ),
    AppRoutes.databaseRemoteConfig: shellAwareModuleEntry(
      routeName: AppRoutes.databaseRemoteConfig,
      defaultBuilder: (_, settings) {
        final arg =
            readRouteArg<Map<String, dynamic>>(settings.arguments) ?? const {};
        final databaseName = arg['databaseName'] as String?;
        final databaseType = arg['databaseType'] as String?;
        if (databaseName == null || databaseType == null) {
          return const NotFoundPage();
        }
        return DatabaseRemoteConfigPage(
          databaseName: databaseName,
          databaseType: databaseType,
        );
      },
    ),
  };
}

RouteEntry _databaseNameEntry(
  String routeName,
  Widget Function(String databaseName) build,
) {
  return shellAwareModuleEntry(
    routeName: routeName,
    defaultBuilder: (_, settings) {
      final arg =
          readRouteArg<Map<String, dynamic>>(settings.arguments) ?? const {};
      final databaseName = arg['databaseName'] as String?;
      if (databaseName == null) {
        return const NotFoundPage();
      }
      return build(databaseName);
    },
  );
}
