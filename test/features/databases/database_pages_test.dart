import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:onepanel_client/data/models/database_models.dart';
import 'package:onepanel_client/features/databases/databases_detail_page.dart';
import 'package:onepanel_client/features/databases/databases_form_page.dart';
import 'package:onepanel_client/features/databases/databases_redis_page.dart';
import 'package:onepanel_client/core/services/databases/databases_service.dart';
import 'package:onepanel_client/features/databases/pages/database_backup_page.dart';
import 'package:onepanel_client/features/databases/pages/database_users_page.dart';
import 'package:onepanel_client/core/services/databases/database_backup_service.dart';
import 'package:onepanel_client/core/services/databases/database_user_service.dart';
import 'package:onepanel_client/l10n/generated/app_localizations.dart';
import 'package:onepanel_client/data/models/backup_account_models.dart'
    as backup;
import 'package:onepanel_client/data/models/common_models.dart';

class _FakeDatabaseDetailService extends DatabasesService {
  _FakeDatabaseDetailService(this.detail);

  final DatabaseDetailData detail;

  @override
  Future<DatabaseDetailData> loadDetail(
    DatabaseListItem item, {
    bool forceRefresh = false,
  }) async =>
      detail;

  @override
  Future<List<String>> loadGrantedUsers(DatabaseListItem item) async {
    return const <String>[];
  }

  @override
  Future<List<String>> checkDeleteDatabase(DatabaseListItem item) async {
    return const <String>['app_users'];
  }

  @override
  Future<void> deleteDatabase(DatabaseListItem item) async {}
}

class _FakeDatabaseBackupPageService extends DatabaseBackupService {
  _FakeDatabaseBackupPageService(this.pageResult);

  final PageResult<backup.BackupRecord> pageResult;

  @override
  Future<PageResult<backup.BackupRecord>> loadRecords(
    DatabaseListItem item, {
    int page = 1,
    int pageSize = 20,
  }) async {
    return pageResult;
  }
}

class _FakeDatabaseUserPageService extends DatabaseUserService {
  _FakeDatabaseUserPageService(this.context);

  final DatabaseUserContext context;

  @override
  Future<DatabaseUserContext> loadContext(DatabaseListItem item) async =>
      context;

  @override
  Future<List<PostgresqlUser>> listPostgresqlUsers(
    DatabaseListItem item,
  ) async =>
      const <PostgresqlUser>[];
}

class _FakeDatabaseRedisPageService extends DatabasesService {
  _FakeDatabaseRedisPageService(this.detail);

  final DatabaseDetailData detail;

  int updateRedisConfigCallCount = 0;
  int updateRedisPersistenceCallCount = 0;

  @override
  Future<DatabaseDetailData> loadDetail(
    DatabaseListItem item, {
    bool forceRefresh = false,
  }) async =>
      detail;

  @override
  Future<void> updateRedisConfig({
    required String database,
    required Map<String, dynamic> payload,
  }) async {
    updateRedisConfigCallCount += 1;
  }

  @override
  Future<void> updateRedisPersistence({
    required String database,
    required Map<String, dynamic> payload,
  }) async {
    updateRedisPersistenceCallCount += 1;
  }
}

Future<void> _pumpWithFrameCap(
  WidgetTester tester, {
  int maxFrames = 120,
  Duration step = const Duration(milliseconds: 16),
}) async {
  for (var i = 0; i < maxFrames; i++) {
    await tester.pump(step);
    if (!tester.binding.hasScheduledFrame) {
      return;
    }
  }
}

void main() {
  testWidgets('DatabaseDetailPage hides unsupported remote actions',
      (tester) async {
    const remoteItem = DatabaseListItem(
      scope: DatabaseScope.remote,
      name: 'remote-db',
      engine: 'mysql',
      source: 'remote',
      address: '10.0.0.1',
      username: 'admin',
    );

    final service = _FakeDatabaseDetailService(
      const DatabaseDetailData(
        item: remoteItem,
        baseInfo: DatabaseBaseInfo(containerName: 'remote'),
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: DatabaseDetailPage(
          item: remoteItem,
          service: service,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Change Password'), findsNothing);
    expect(find.text('Bind User'), findsNothing);
  });

  testWidgets('DatabaseDetailPage opens delete confirmation with dependencies',
      (tester) async {
    const mysqlItem = DatabaseListItem(
      id: 7,
      scope: DatabaseScope.mysql,
      name: 'shop',
      engine: 'mysql',
      source: 'local',
      database: 'shop',
    );

    final service = _FakeDatabaseDetailService(
      const DatabaseDetailData(
        item: mysqlItem,
        baseInfo: DatabaseBaseInfo(containerName: 'mysql'),
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: DatabaseDetailPage(
          item: mysqlItem,
          service: service,
        ),
      ),
    );
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    await tester.tap(find.byTooltip('Delete'));
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(find.textContaining('dependent'), findsOneWidget);
  });

  testWidgets('DatabaseFormPage excludes redis from creatable scopes',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const DatabaseFormPage(initialScope: DatabaseScope.redis),
      ),
    );
    await _pumpWithFrameCap(tester);

    expect(find.text('mysql'), findsWidgets);
    expect(find.text('redis'), findsNothing);

    await tester.tap(find.byType(DropdownButtonFormField<DatabaseScope>));
    await _pumpWithFrameCap(tester);

    expect(find.text('mysql'), findsWidgets);
    expect(find.text('postgresql'), findsOneWidget);
    expect(find.text('remote'), findsOneWidget);
    expect(find.text('redis'), findsNothing);
  });

  testWidgets('DatabaseDetailPage shows management entries for mysql',
      (tester) async {
    const mysqlItem = DatabaseListItem(
      scope: DatabaseScope.mysql,
      name: 'app_db',
      engine: 'mysql-main',
      source: 'local',
    );

    final service = _FakeDatabaseDetailService(
      const DatabaseDetailData(item: mysqlItem),
    );

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: DatabaseDetailPage(item: mysqlItem, service: service),
      ),
    );
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(find.text('Backups', skipOffstage: false), findsOneWidget);
    expect(find.text('Users', skipOffstage: false), findsOneWidget);
  });

  testWidgets('DatabaseBackupPage renders empty state', (tester) async {
    const mysqlItem = DatabaseListItem(
      scope: DatabaseScope.mysql,
      name: 'app_db',
      engine: 'mysql-main',
      source: 'local',
    );

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: DatabaseBackupPage(
          item: mysqlItem,
          service: _FakeDatabaseBackupPageService(
            const PageResult(items: [], total: 0),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Backups'), findsOneWidget);
    expect(find.text('No backup records yet.'), findsOneWidget);
  });

  testWidgets('DatabaseUsersPage shows privilege card for postgresql',
      (tester) async {
    const pgItem = DatabaseListItem(
      scope: DatabaseScope.postgresql,
      name: 'app_db',
      engine: 'pg-main',
      source: 'local',
      username: 'db_user',
    );

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: DatabaseUsersPage(
          item: pgItem,
          service: _FakeDatabaseUserPageService(
            const DatabaseUserContext(
              supportsBinding: true,
              supportsPrivileges: true,
              currentUsername: 'db_user',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await tester.pumpAndSettle();

    expect(find.text('Update Privileges'), findsWidgets);
  });

  testWidgets('DatabaseRedisPage save actions trigger write requests',
      (tester) async {
    tester.view.physicalSize = const Size(2400, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const redisItem = DatabaseListItem(
      scope: DatabaseScope.redis,
      name: 'redis-main',
      engine: 'redis',
      source: 'local',
    );

    final service = _FakeDatabaseRedisPageService(
      const DatabaseDetailData(
        item: redisItem,
        redisConfig: {'timeout': '30', 'maxclients': '1000'},
        redisPersistence: {'appendonly': 'yes', 'save': '900 1'},
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: DatabaseRedisPage(
          item: redisItem,
          service: service,
        ),
      ),
    );
    await _pumpWithFrameCap(tester);

    final saveButtons = find.widgetWithText(FilledButton, 'Save');
    await tester.tap(saveButtons.first);
    await _pumpWithFrameCap(tester);

    await tester.tap(saveButtons.last);
    await _pumpWithFrameCap(tester);

    expect(service.updateRedisConfigCallCount, 1);
    expect(service.updateRedisPersistenceCallCount, 1);
  });
}
