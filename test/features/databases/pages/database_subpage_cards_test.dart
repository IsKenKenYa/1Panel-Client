import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/api/v2/database_v2.dart';
import 'package:onepanel_client/core/network/dio_client.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/theme/app_theme.dart';
import 'package:onepanel_client/data/repositories/database_repository.dart';
import 'package:onepanel_client/features/databases/pages/database_mongodb_page.dart';
import 'package:onepanel_client/features/databases/pages/database_pg_privileges_page.dart';
import 'package:onepanel_client/features/databases/pages/database_redis_persistence_page.dart';
import 'package:onepanel_client/features/databases/pages/database_remote_config_page.dart';
import 'package:onepanel_client/features/databases/pages/database_slow_log_page.dart';
import 'package:onepanel_client/l10n/generated/app_localizations.dart';
import 'package:onepanel_client/shared/widgets/app_card.dart';
import 'package:onepanel_client/shared/widgets/app_skeleton.dart';
import 'package:onepanel_client/shared/widgets/operations/module_empty_state_widget.dart';
import 'package:onepanel_client/shared/widgets/operations/module_error_state_widget.dart';
import 'package:onepanel_client/shared/widgets/section_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 数据库子页数据替身：按请求路径应答 V2 信封，不触网，并记录写请求体。
class _DatabaseApiFixture {
  List<Map<String, dynamic>> mongodbItems = <Map<String, dynamic>>[];
  List<Map<String, dynamic>> pgItems = <Map<String, dynamic>>[];
  List<Map<String, dynamic>> slowLogs = <Map<String, dynamic>>[];
  Map<String, dynamic> redisConfig = <String, dynamic>{
    'aofEnable': true,
    'rdbEnable': false,
  };
  Map<String, dynamic> remoteConfig = <String, dynamic>{
    'address': '10.0.0.5',
    'port': 5432,
    'username': 'ops',
    'password': 'secret',
    'version': '15',
    'timeout': 30,
    'description': 'prod',
  };
  bool fail = false;
  bool checkResult = true;
  Completer<void>? gate;
  final List<String> paths = <String>[];
  final List<Map<String, dynamic>> writes = <Map<String, dynamic>>[];

  Future<ResponseBody> handle(RequestOptions options) async {
    final gateFuture = gate;
    if (gateFuture != null) {
      await gateFuture.future;
    }
    paths.add(options.uri.path);
    if (fail) {
      return _jsonBody(
        <String, dynamic>{'code': 400, 'message': 'query failed'},
        status: 400,
      );
    }
    final path = options.uri.path;
    if (path.endsWith('/databases/mongodb/search')) {
      return _pageBody(mongodbItems);
    }
    if (path.endsWith('/databases/pg/search')) {
      return _pageBody(pgItems);
    }
    if (path.endsWith('/databases/variables')) {
      return _dataBody(<String, dynamic>{'slowLogs': slowLogs});
    }
    if (path.endsWith('/databases/redis/persistence/conf')) {
      return _dataBody(redisConfig);
    }
    if (path.endsWith('/databases/redis/persistence/update')) {
      final body = Map<String, dynamic>.from(options.data as Map);
      writes.add(<String, dynamic>{'path': path, ...body});
      if (body.containsKey('aofEnable')) {
        redisConfig['aofEnable'] = body['aofEnable'];
      }
      if (body.containsKey('rdbEnable')) {
        redisConfig['rdbEnable'] = body['rdbEnable'];
      }
      return _okBody();
    }
    if (path.endsWith('/databases/db/check')) {
      final body = Map<String, dynamic>.from(options.data as Map);
      writes.add(<String, dynamic>{'path': path, ...body});
      return _dataBody(checkResult);
    }
    if (path.endsWith('/databases/db/update')) {
      final body = Map<String, dynamic>.from(options.data as Map);
      writes.add(<String, dynamic>{'path': path, ...body});
      return _okBody();
    }
    if (options.method == 'GET' && path.contains('/databases/db/')) {
      return _dataBody(remoteConfig);
    }
    return _jsonBody(
      <String, dynamic>{'code': 404, 'message': 'unexpected path: $path'},
      status: 404,
    );
  }
}

DatabaseRepository _repository(_DatabaseApiFixture fixture) {
  final client = DioClient(baseUrl: 'http://localhost:9', apiKey: 'test-key');
  client.dio.httpClientAdapter = _FakeAdapter(fixture.handle);
  return DatabaseRepository(api: DatabaseV2Api(client));
}

Future<void> _pumpPage(
  WidgetTester tester,
  Widget page, {
  bool settle = true,
  Locale locale = const Locale('en'),
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.getLightTheme(),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: locale,
      home: page,
    ),
  );
  await tester.pump();
  if (settle) {
    await tester.pumpAndSettle();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('MongoDB 子页', () {
    testWidgets('首屏骨架屏后按 AppCard 渲染库名与大小', (tester) async {
      final fixture = _DatabaseApiFixture()
        ..gate = Completer<void>()
        ..mongodbItems = <Map<String, dynamic>>[
          <String, dynamic>{'name': 'mongo_a', 'size': '12 MB'},
          <String, dynamic>{'name': 'mongo_b', 'size': '48 MB'},
        ];
      await _pumpPage(
        tester,
        DatabaseMongodbPage(
          databaseName: 'mongo_db',
          repository: _repository(fixture),
        ),
        settle: false,
      );

      expect(find.byType(AppSkeletonList), findsOneWidget);
      expect(find.byType(AppCard), findsNothing);

      fixture.gate!.complete();
      await tester.pumpAndSettle();

      expect(find.byType(AppCard), findsNWidgets(2));
      expect(find.byType(Card), findsNWidgets(2), reason: '卡片只由 AppCard 提供');
      expect(find.text('mongo_a'), findsOneWidget);
      expect(find.text('Size: 12 MB'), findsOneWidget);
      expect(find.text('mongo_b'), findsOneWidget);
      expect(find.text('Size: 48 MB'), findsOneWidget);
      final badge = tester.widget<SectionEntryIconBadge>(
        find.byType(SectionEntryIconBadge).first,
      );
      expect(badge.icon, Icons.storage_outlined);
      expect(badge.color, AppDesignTokens.accentTeal);
      expect(tester.takeException(), isNull);
    });

    testWidgets('空列表使用标准空态', (tester) async {
      await _pumpPage(
        tester,
        DatabaseMongodbPage(
          databaseName: 'mongo_db',
          repository: _repository(_DatabaseApiFixture()),
        ),
      );

      expect(find.byType(ModuleEmptyStateWidget), findsOneWidget);
      expect(find.text('No databases'), findsOneWidget);
      expect(find.byType(AppCard), findsNothing);
    });

    testWidgets('加载失败显示标准错误态并可重试', (tester) async {
      final fixture = _DatabaseApiFixture()
        ..fail = true
        ..mongodbItems = <Map<String, dynamic>>[
          <String, dynamic>{'name': 'mongo_a', 'size': '12 MB'},
        ];
      await _pumpPage(
        tester,
        DatabaseMongodbPage(
          databaseName: 'mongo_db',
          repository: _repository(fixture),
        ),
      );

      expect(find.byType(ModuleErrorStateWidget), findsOneWidget);
      expect(find.byType(AppCard), findsNothing);

      fixture.fail = false;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();

      expect(find.byType(ModuleErrorStateWidget), findsNothing);
      expect(find.byType(AppCard), findsOneWidget);
      expect(find.text('mongo_a'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('PostgreSQL 权限子页', () {
    testWidgets('按 AppCard 渲染库名与权限摘要', (tester) async {
      final fixture = _DatabaseApiFixture()
        ..pgItems = <Map<String, dynamic>>[
          <String, dynamic>{'name': 'pg_a', 'privileges': 'read, write'},
          <String, dynamic>{'name': 'pg_b', 'privileges': 'read'},
        ];
      await _pumpPage(
        tester,
        DatabasePgPrivilegesPage(
          databaseName: 'pg_db',
          repository: _repository(fixture),
        ),
      );

      expect(find.byType(AppCard), findsNWidgets(2));
      expect(find.byType(Card), findsNWidgets(2));
      expect(find.text('pg_a'), findsOneWidget);
      expect(find.text('Privileges: read, write'), findsOneWidget);
      expect(find.text('pg_b'), findsOneWidget);
      expect(find.text('Privileges: read'), findsOneWidget);
      final badge = tester.widget<SectionEntryIconBadge>(
        find.byType(SectionEntryIconBadge).first,
      );
      expect(badge.icon, Icons.verified_user_outlined);
      expect(badge.color, AppDesignTokens.accentIndigo);
      expect(tester.takeException(), isNull);
    });

    testWidgets('空列表使用标准空态', (tester) async {
      await _pumpPage(
        tester,
        DatabasePgPrivilegesPage(
          databaseName: 'pg_db',
          repository: _repository(_DatabaseApiFixture()),
        ),
      );

      expect(find.byType(ModuleEmptyStateWidget), findsOneWidget);
      expect(find.text('No privileges'), findsOneWidget);
      expect(find.byType(AppCard), findsNothing);
    });

    testWidgets('加载失败显示标准错误态', (tester) async {
      final fixture = _DatabaseApiFixture()..fail = true;
      await _pumpPage(
        tester,
        DatabasePgPrivilegesPage(
          databaseName: 'pg_db',
          repository: _repository(fixture),
        ),
      );

      expect(find.byType(ModuleErrorStateWidget), findsOneWidget);
      expect(find.byType(AppCard), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  group('慢日志子页', () {
    testWidgets('按 AppCard 渲染 SQL 与时间、耗时摘要', (tester) async {
      final fixture = _DatabaseApiFixture()
        ..slowLogs = <Map<String, dynamic>>[
          <String, dynamic>{
            'sql': 'SELECT * FROM users WHERE id = 1',
            'time': '2026-12-14 10:00:00',
            'duration': '1.25',
          },
        ];
      await _pumpPage(
        tester,
        DatabaseSlowLogPage(
          databaseName: 'mysql_db',
          repository: _repository(fixture),
        ),
      );

      expect(find.byType(AppCard), findsOneWidget);
      expect(find.byType(Card), findsOneWidget);
      expect(find.text('SELECT * FROM users WHERE id = 1'), findsOneWidget);
      expect(
        find.text('Time: 2026-12-14 10:00:00 | Duration: 1.25s'),
        findsOneWidget,
      );
      final badge = tester.widget<SectionEntryIconBadge>(
        find.byType(SectionEntryIconBadge),
      );
      expect(badge.icon, Icons.timer_outlined);
      expect(badge.color, AppDesignTokens.accentOrange);
      expect(tester.takeException(), isNull);
    });

    testWidgets('空列表使用标准空态', (tester) async {
      await _pumpPage(
        tester,
        DatabaseSlowLogPage(
          databaseName: 'mysql_db',
          repository: _repository(_DatabaseApiFixture()),
        ),
      );

      expect(find.byType(ModuleEmptyStateWidget), findsOneWidget);
      expect(find.text('No slow queries'), findsOneWidget);
      expect(find.byType(AppCard), findsNothing);
    });

    testWidgets('加载失败显示标准错误态', (tester) async {
      final fixture = _DatabaseApiFixture()..fail = true;
      await _pumpPage(
        tester,
        DatabaseSlowLogPage(
          databaseName: 'mysql_db',
          repository: _repository(fixture),
        ),
      );

      expect(find.byType(ModuleErrorStateWidget), findsOneWidget);
      expect(find.byType(AppCard), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  group('Redis 持久化子页', () {
    testWidgets('开关卡片改由 SectionCard 承载并保持保存请求', (tester) async {
      final fixture = _DatabaseApiFixture();
      await _pumpPage(
        tester,
        DatabaseRedisPersistencePage(
          databaseName: 'redis_db',
          repository: _repository(fixture),
        ),
      );

      expect(find.byType(SectionCard), findsOneWidget);
      expect(find.byType(AppCard), findsNothing);
      expect(find.byType(Card), findsOneWidget, reason: '卡片只由 SectionCard 提供');
      expect(find.text('AOF Persistence'), findsOneWidget);
      expect(find.text('RDB Persistence'), findsOneWidget);

      final switches = tester
          .widgetList<SwitchListTile>(find.byType(SwitchListTile))
          .toList(growable: false);
      expect(switches.length, 2);
      expect(switches[0].value, isTrue);
      expect(switches[1].value, isFalse);

      await tester.tap(find.byType(SwitchListTile).first);
      await tester.pumpAndSettle();

      expect(fixture.writes, <Map<String, dynamic>>[
        <String, dynamic>{
          'path': '/api/v2/databases/redis/persistence/update',
          'database': 'redis_db',
          'aofEnable': false,
        },
      ]);
      final updated = tester
          .widgetList<SwitchListTile>(find.byType(SwitchListTile))
          .toList(growable: false);
      expect(updated[0].value, isFalse, reason: '保存后重新加载配置');
      expect(tester.takeException(), isNull);
    });

    testWidgets('保存请求挂起期间页面销毁，完成后不重新加载也不抛异常', (tester) async {
      final fixture = _DatabaseApiFixture();
      await _pumpPage(
        tester,
        DatabaseRedisPersistencePage(
          databaseName: 'redis_db',
          repository: _repository(fixture),
        ),
      );
      expect(
        fixture.paths.where((path) => path.endsWith('/persistence/conf')),
        hasLength(1),
      );

      final gate = Completer<void>();
      fixture.gate = gate;
      await tester.tap(find.byType(SwitchListTile).first);
      await tester.pump();
      await tester.pumpWidget(const SizedBox());
      gate.complete();
      await tester.pumpAndSettle();

      expect(fixture.writes, hasLength(1));
      expect(
        fixture.paths.where((path) => path.endsWith('/persistence/conf')),
        hasLength(1),
        reason: '页面销毁后不再调用配置加载',
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('加载失败显示标准错误态', (tester) async {
      final fixture = _DatabaseApiFixture()..fail = true;
      await _pumpPage(
        tester,
        DatabaseRedisPersistencePage(
          databaseName: 'redis_db',
          repository: _repository(fixture),
        ),
      );

      expect(find.byType(ModuleErrorStateWidget), findsOneWidget);
      expect(find.byType(SectionCard), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  group('远程数据库配置子页', () {
    testWidgets('表单由 SectionCard 承载，预填配置并可测试与保存', (tester) async {
      final fixture = _DatabaseApiFixture();
      await _pumpPage(
        tester,
        DatabaseRemoteConfigPage(
          databaseName: 'pg_db',
          databaseType: 'postgresql',
          repository: _repository(fixture),
        ),
      );

      expect(find.byType(SectionCard), findsOneWidget);
      expect(find.byType(Card), findsOneWidget);
      expect(find.byType(AppCard), findsNothing);
      expect(find.text('10.0.0.5'), findsOneWidget);
      expect(find.text('5432'), findsOneWidget);
      expect(find.text('ops'), findsOneWidget);

      final saveFinder = find.widgetWithText(FilledButton, 'Save');
      expect(tester.widget<FilledButton>(saveFinder).onPressed, isNull,
          reason: '未测试连接通过前保存按钮禁用');

      await tester.tap(find.text('Test Connection'));
      await tester.pumpAndSettle();
      expect(
        fixture.writes.any(
          (write) =>
              write['path'] == '/api/v2/databases/db/check' &&
              write['name'] == 'pg_db' &&
              write['type'] == 'postgresql' &&
              write['address'] == '10.0.0.5',
        ),
        isTrue,
      );
      expect(find.text('Connection test passed'), findsOneWidget);

      await tester.tap(saveFinder);
      await tester.pumpAndSettle();
      expect(
        fixture.writes.any(
          (write) =>
              write['path'] == '/api/v2/databases/db/update' &&
              write['name'] == 'pg_db' &&
              write['type'] == 'postgresql' &&
              write['from'] == 'remote',
        ),
        isTrue,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('加载失败显示标准错误态并可重试', (tester) async {
      final fixture = _DatabaseApiFixture()..fail = true;
      await _pumpPage(
        tester,
        DatabaseRemoteConfigPage(
          databaseName: 'pg_db',
          databaseType: 'postgresql',
          repository: _repository(fixture),
        ),
      );

      expect(find.byType(ModuleErrorStateWidget), findsOneWidget);
      expect(find.byType(SectionCard), findsNothing);

      fixture.fail = false;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();

      expect(find.byType(ModuleErrorStateWidget), findsNothing);
      expect(find.byType(SectionCard), findsOneWidget);
      expect(find.text('10.0.0.5'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}

ResponseBody _pageBody(List<Map<String, dynamic>> items) {
  return _dataBody(<String, dynamic>{
    'items': items,
    'total': items.length,
  });
}

ResponseBody _dataBody(Object data) {
  return _jsonBody(<String, dynamic>{
    'code': 200,
    'message': 'success',
    'data': data,
  });
}

ResponseBody _okBody() {
  return _jsonBody(<String, dynamic>{'code': 200, 'message': 'success'});
}

ResponseBody _jsonBody(dynamic payload, {int status = 200}) {
  return ResponseBody.fromString(
    jsonEncode(payload),
    status,
    headers: <String, List<String>>{
      Headers.contentTypeHeader: <String>[Headers.jsonContentType],
    },
  );
}

class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this._responder);

  final Future<ResponseBody> Function(RequestOptions options) _responder;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    return _responder(options);
  }

  @override
  void close({bool force = false}) {}
}
