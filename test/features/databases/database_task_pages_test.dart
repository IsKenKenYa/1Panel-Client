import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/features/databases/databases_remote_page.dart';
import 'package:onepanel_client/features/databases/pages/database_mongodb_page.dart';
import 'package:onepanel_client/features/databases/pages/database_mysql_variables_page.dart';
import 'package:onepanel_client/features/databases/pages/database_pg_privileges_page.dart';
import 'package:onepanel_client/features/databases/pages/database_redis_persistence_page.dart';
import 'package:onepanel_client/features/databases/pages/database_remote_config_page.dart';
import 'package:onepanel_client/features/databases/pages/database_slow_log_page.dart';
import 'package:onepanel_client/l10n/generated/app_localizations.dart';

Widget _wrap(Widget child) {
  return MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    locale: const Locale('en'),
    home: child,
  );
}

void main() {
  testWidgets('远程数据库页呈现页面骨架', (tester) async {
    await tester.pumpWidget(_wrap(const DatabaseRemotePage()));
    await tester.pump();

    expect(find.byType(DatabaseRemotePage), findsOneWidget);
  });

  testWidgets('MongoDB 详情页呈现库名', (tester) async {
    await tester.pumpWidget(
      _wrap(const DatabaseMongodbPage(databaseName: 'mongo_db')),
    );
    await tester.pump();

    expect(find.textContaining('mongo_db'), findsOneWidget);
  });

  testWidgets('MySQL 变量页呈现标题', (tester) async {
    await tester.pumpWidget(
      _wrap(const DatabaseMysqlVariablesPage(databaseName: 'mysql_db')),
    );
    await tester.pump();

    expect(find.byType(DatabaseMysqlVariablesPage), findsOneWidget);
  });

  testWidgets('PostgreSQL 权限页呈现标题', (tester) async {
    await tester.pumpWidget(
      _wrap(const DatabasePgPrivilegesPage(databaseName: 'pg_db')),
    );
    await tester.pump();

    expect(find.byType(DatabasePgPrivilegesPage), findsOneWidget);
  });

  testWidgets('Redis 持久化页呈现标题', (tester) async {
    await tester.pumpWidget(
      _wrap(const DatabaseRedisPersistencePage(databaseName: 'redis_db')),
    );
    await tester.pump();

    expect(find.byType(DatabaseRedisPersistencePage), findsOneWidget);
  });

  testWidgets('远程访问配置页呈现标题', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const DatabaseRemoteConfigPage(
          databaseName: 'pg_db',
          databaseType: 'postgresql',
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(DatabaseRemoteConfigPage), findsOneWidget);
  });

  testWidgets('慢日志页呈现标题', (tester) async {
    await tester.pumpWidget(
      _wrap(const DatabaseSlowLogPage(databaseName: 'mysql_db')),
    );
    await tester.pump();

    expect(find.byType(DatabaseSlowLogPage), findsOneWidget);
  });
}
