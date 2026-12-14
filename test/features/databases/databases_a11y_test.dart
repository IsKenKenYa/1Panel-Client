import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/core/config/api_config.dart';
import 'package:onepanel_client/core/platform/platform_capabilities.dart';
import 'package:onepanel_client/core/theme/app_theme.dart';
import 'package:onepanel_client/data/models/common_models.dart';
import 'package:onepanel_client/data/models/database_models.dart';
import 'package:onepanel_client/features/databases/databases_page.dart';
import 'package:onepanel_client/core/services/databases/databases_service.dart';
import 'package:onepanel_client/l10n/generated/app_localizations.dart';
import 'package:onepanel_client/shared/shell/controllers/current_server_controller.dart';
import 'package:onepanel_client/shared/widgets/app_skeleton.dart';
import 'package:provider/provider.dart';

import '../../support/a11y/page_a11y_probe.dart';

/// 数据库列表数据来自 1Panel 接口，widget 用例需要确定的快照才能渲染「有数据」状态。
/// 这里为四个页签各给出与真实返回结构一致的条目，并通过 [DatabasesPage] 的服务入口注入。
class _FixtureDatabasesService extends DatabasesService {
  _FixtureDatabasesService({
    this.targets = const <DatabaseScope, List<DatabaseListItem>>{},
    this.items = const <DatabaseScope, List<DatabaseListItem>>{},
  });

  final Map<DatabaseScope, List<DatabaseListItem>> targets;
  final Map<DatabaseScope, List<DatabaseListItem>> items;

  @override
  Future<List<DatabaseListItem>> loadDatabaseTargets(
    DatabaseScope scope, {
    bool forceRefresh = false,
  }) async {
    return targets[scope] ?? const <DatabaseListItem>[];
  }

  @override
  Future<PageResult<DatabaseListItem>> loadPage({
    required DatabaseScope scope,
    String? targetDatabase,
    String? query,
    int page = 1,
    int pageSize = 20,
    bool forceRefresh = false,
  }) async {
    final scoped = items[scope] ?? const <DatabaseListItem>[];
    return PageResult<DatabaseListItem>(
      items: scoped,
      total: scoped.length,
      page: page,
      pageSize: pageSize,
    );
  }
}

/// 列表请求一直未返回的服务替身，用于渲染「加载中」状态。
class _PendingDatabasesService extends DatabasesService {
  _PendingDatabasesService({this.targets = const <DatabaseListItem>[]});

  final List<DatabaseListItem> targets;
  final Completer<PageResult<DatabaseListItem>> _pending =
      Completer<PageResult<DatabaseListItem>>();

  @override
  Future<List<DatabaseListItem>> loadDatabaseTargets(
    DatabaseScope scope, {
    bool forceRefresh = false,
  }) async {
    return targets;
  }

  @override
  Future<PageResult<DatabaseListItem>> loadPage({
    required DatabaseScope scope,
    String? targetDatabase,
    String? query,
    int page = 1,
    int pageSize = 20,
    bool forceRefresh = false,
  }) {
    return _pending.future;
  }
}

/// 已选中服务器的控制器替身，让页面渲染真实列表而不是「请选择服务器」。
class _ActiveServerController extends CurrentServerController {
  static final ApiConfig _server = ApiConfig(
    id: 'server-1',
    name: 'demo-panel',
    url: 'https://demo.example.com',
    apiKey: 'fixture-key',
  );

  @override
  bool get hasServer => true;

  @override
  ApiConfig? get currentServer => _server;

  @override
  String? get currentServerId => _server.id;
}

const DatabaseListItem _mysqlTarget = DatabaseListItem(
  scope: DatabaseScope.mysql,
  name: 'mysql-main',
  engine: 'mysql',
  source: 'local',
);

const DatabaseListItem _postgresqlTarget = DatabaseListItem(
  scope: DatabaseScope.postgresql,
  name: 'pg-main',
  engine: 'postgresql',
  source: 'local',
);

const DatabaseListItem _mongodbTarget = DatabaseListItem(
  scope: DatabaseScope.mongodb,
  name: 'mongo-main',
  engine: 'mongodb',
  source: 'local',
);

const List<DatabaseListItem> _mysqlItems = <DatabaseListItem>[
  DatabaseListItem(
    scope: DatabaseScope.mysql,
    id: 1,
    name: 'shop',
    engine: 'mysql',
    source: 'local',
    targetDatabase: 'mysql-main',
    instanceLabel: 'mysql-main',
    database: 'shop',
    version: '8.4.3',
    username: 'shop_user',
    status: 'running',
    address: '10.0.0.2',
    port: 3306,
    raw: <String, dynamic>{'charset': 'utf8mb4'},
  ),
  DatabaseListItem(
    scope: DatabaseScope.mysql,
    id: 2,
    name: 'analytics',
    engine: 'mysql',
    source: 'remote',
    targetDatabase: 'mysql-main',
    version: '8.0.36',
    status: 'stopped',
  ),
  DatabaseListItem(
    scope: DatabaseScope.mysql,
    id: 3,
    name: 'archive',
    engine: 'mysql',
    source: 'local',
    targetDatabase: 'mysql-main',
    version: '8.4.3',
    username: 'archive_user',
    status: 'running',
    address: '10.0.0.5',
    port: 3306,
  ),
];

const List<DatabaseListItem> _postgresqlItems = <DatabaseListItem>[
  DatabaseListItem(
    scope: DatabaseScope.postgresql,
    id: 11,
    name: 'orders',
    engine: 'postgresql',
    source: 'local',
    targetDatabase: 'pg-main',
    version: '16.4',
    username: 'pg_user',
    status: 'running',
    address: '10.0.0.3',
    port: 5432,
    raw: <String, dynamic>{'format': 'UTF8'},
  ),
];

const List<DatabaseListItem> _mongodbItems = <DatabaseListItem>[
  DatabaseListItem(
    scope: DatabaseScope.mongodb,
    id: 21,
    name: 'events',
    engine: 'mongodb',
    source: 'local',
    targetDatabase: 'mongo-main',
    version: '7.0.12',
    status: 'running',
  ),
];

const List<DatabaseListItem> _redisItems = <DatabaseListItem>[
  DatabaseListItem(
    scope: DatabaseScope.redis,
    id: 31,
    name: 'cache',
    engine: 'redis',
    source: 'local',
    version: '7.2.5',
    status: 'running',
    address: '10.0.0.4',
    port: 6379,
  ),
];

_FixtureDatabasesService _fixtureService() {
  return _FixtureDatabasesService(
    targets: const <DatabaseScope, List<DatabaseListItem>>{
      DatabaseScope.mysql: <DatabaseListItem>[_mysqlTarget],
      DatabaseScope.postgresql: <DatabaseListItem>[_postgresqlTarget],
      DatabaseScope.mongodb: <DatabaseListItem>[_mongodbTarget],
    },
    items: const <DatabaseScope, List<DatabaseListItem>>{
      DatabaseScope.mysql: _mysqlItems,
      DatabaseScope.postgresql: _postgresqlItems,
      DatabaseScope.mongodb: _mongodbItems,
      DatabaseScope.redis: _redisItems,
    },
  );
}

/// 渲染整页数据库列表。
///
/// [service] 提供列表数据；[tabLabel] 非空时切换到该页签再返回。
/// [logicalSize] 默认取手机宽度配足够高的视口：语义树会裁掉滚动视口以外的节点，
/// 视口太矮时列表后段的卡片根本不会进入检查范围，手机宽度又是交互组件排布最紧凑的断点。
Future<void> _pumpDatabases(
  WidgetTester tester, {
  required DatabasesService service,
  String? tabLabel,
  Size logicalSize = const Size(390, 1600),
}) async {
  // 页面布局只由视口宽度决定，固定移动宿主避免宿主平台影响断点判定。
  PlatformCapabilities.setTargetPlatformForTest(TargetPlatform.android);
  addTearDown(() => PlatformCapabilities.setTargetPlatformForTest(null));

  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = logicalSize;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<CurrentServerController>.value(
          value: _ActiveServerController(),
        ),
      ],
      child: MaterialApp(
        theme: AppTheme.getLightTheme(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
        home: DatabasesPage(service: service),
      ),
    ),
  );
  // 骨架屏持续动画，等待全部动画稳定会一直等到超时；这里只推进到首帧布局与入场动画结束。
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pump();

  if (tabLabel != null) {
    await tester.tap(
      find.descendant(of: find.byType(TabBar), matching: find.text(tabLabel)),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();
  }
}

List<String> _violationsOfKind(List<String> violations, String kind) {
  return violations
      .where((violation) => violation.startsWith(kind))
      .toList(growable: false);
}

/// 可点击节点的可访问名称：优先取 `label`，没有时取 `tooltip`。
///
/// 返回列表保留重复项，用例可以按名称统计同类交互组件的数量。
Future<List<String>> _tappableNames(WidgetTester tester) async {
  final nodes = await collectTappableNodes(tester);
  final names = <String>[];
  for (final node in nodes) {
    final data = node.getSemanticsData();
    final label = data.label.trim();
    names.add(label.isNotEmpty ? label : data.tooltip.trim());
  }
  return names;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('数据库列表语义标签', () {
    testWidgets('有数据状态没有可点击节点缺少语义标签', (tester) async {
      await _pumpDatabases(tester, service: _fixtureService());

      final names = await _tappableNames(tester);
      // 断言遍历确实覆盖到了页面上的交互组件与列表卡，避免违规列表为空时形成假通过。
      expect(names, anyElement(contains('MySQL')));
      expect(names, anyElement(contains('PostgreSQL')));
      expect(names, anyElement(contains('MongoDB')));
      expect(names, anyElement(contains('Redis')));
      expect(names, contains('Refresh'));
      expect(names, contains('Create'));
      expect(names, contains('demo-panel'));
      // 三张列表卡各自的行内操作：更多、复制与刷新。
      expect(names.where((name) => name == 'More'), hasLength(3));
      expect(names.where((name) => name == 'Copy'), hasLength(3));
      expect(names.where((name) => name == 'Refresh'), hasLength(4));
      // 列表卡本身也是可点击入口，名称合并了卡片上的可见文本。
      expect(names, anyElement(startsWith('shop')));
      expect(names, anyElement(startsWith('analytics')));
      expect(names, anyElement(startsWith('archive')));

      final unlabeled = _violationsOfKind(
        await collectTappableA11yViolations(tester),
        kUnlabeledViolationKind,
      );

      expect(unlabeled, isEmpty, reason: unlabeled.join('\n'));
    });

    testWidgets('加载中状态没有可点击节点缺少语义标签', (tester) async {
      await _pumpDatabases(
        tester,
        service: _PendingDatabasesService(
          targets: const <DatabaseListItem>[_mysqlTarget],
        ),
      );

      expect(find.byType(AppSkeletonList), findsOneWidget);
      expect(find.text('shop'), findsNothing);

      final names = await _tappableNames(tester);
      expect(names, anyElement(contains('MySQL')));
      expect(names, anyElement(contains('PostgreSQL')));
      expect(names, contains('demo-panel'));

      final unlabeled = _violationsOfKind(
        await collectTappableA11yViolations(tester),
        kUnlabeledViolationKind,
      );

      expect(unlabeled, isEmpty, reason: unlabeled.join('\n'));
    });

    for (final (tab, itemName) in <(String, String)>[
      ('PostgreSQL', 'orders'),
      ('MongoDB', 'events'),
      ('Redis', 'cache'),
    ]) {
      testWidgets('$tab 页签没有可点击节点缺少语义标签', (tester) async {
        await _pumpDatabases(
          tester,
          service: _fixtureService(),
          tabLabel: tab,
          logicalSize: const Size(1280, 1600),
        );

        final names = await _tappableNames(tester);
        expect(names, anyElement(contains(tab)));
        expect(names, anyElement(startsWith(itemName)));
        expect(names, contains('More'));
        expect(names, contains('Copy'));

        final unlabeled = _violationsOfKind(
          await collectTappableA11yViolations(tester),
          kUnlabeledViolationKind,
        );

        expect(unlabeled, isEmpty, reason: unlabeled.join('\n'));
      });
    }
  });

  group('数据库列表触控目标', () {
    testWidgets('有数据状态可点击节点不小于 48x48 逻辑像素', (tester) async {
      await _pumpDatabases(tester, service: _fixtureService());

      final names = await _tappableNames(tester);
      expect(names, contains('Refresh'));
      expect(names, contains('Create'));
      expect(names, contains('More'));
      expect(names, contains('Copy'));

      final tooSmall = _violationsOfKind(
        await collectTappableA11yViolations(tester),
        kSmallTapTargetViolationKind,
      );

      expect(tooSmall, isEmpty, reason: tooSmall.join('\n'));
    });

    testWidgets('加载中状态可点击节点不小于 48x48 逻辑像素', (tester) async {
      await _pumpDatabases(
        tester,
        service: _PendingDatabasesService(
          targets: const <DatabaseListItem>[_mysqlTarget],
        ),
      );

      final names = await _tappableNames(tester);
      expect(names, anyElement(contains('MySQL')));
      expect(names, contains('demo-panel'));

      final tooSmall = _violationsOfKind(
        await collectTappableA11yViolations(tester),
        kSmallTapTargetViolationKind,
      );

      expect(tooSmall, isEmpty, reason: tooSmall.join('\n'));
    });

    testWidgets('行内纯图标按钮都有 tooltip 且命中区达标', (tester) async {
      await _pumpDatabases(tester, service: _fixtureService());

      final iconButtons = tester.widgetList<IconButton>(
        find.byType(IconButton),
      );
      // 工具栏刷新与三张列表卡的刷新按钮都是纯图标按钮。
      expect(iconButtons, hasLength(4));
      for (final button in iconButtons) {
        expect(
          button.tooltip?.trim(),
          isNotEmpty,
          reason: 'IconButton 缺少 tooltip',
        );
      }

      final names = await _tappableNames(tester);
      for (final button in iconButtons) {
        expect(names, contains(button.tooltip!.trim()));
      }

      final tooSmall = _violationsOfKind(
        await collectTappableA11yViolations(tester),
        kSmallTapTargetViolationKind,
      );

      expect(tooSmall, isEmpty, reason: tooSmall.join('\n'));
    });
  });

  group('数据库列表三断点布局', () {
    const breakpoints = <(String, Size)>[
      ('手机 390x844', Size(390, 844)),
      ('平板 820x1180', Size(820, 1180)),
      ('桌面 1280x800', Size(1280, 800)),
    ];

    for (final (label, size) in breakpoints) {
      testWidgets('$label 无溢出且数据库卡与关键操作可见', (tester) async {
        await _pumpDatabases(
          tester,
          service: _fixtureService(),
          logicalSize: size,
        );

        expect(tester.takeException(), isNull, reason: '$label 出现布局异常');

        final names = await _tappableNames(tester);

        // 页签、刷新入口、新建入口与目标实例筛选在三个断点下都必须可点。
        expect(find.byType(TabBar), findsOneWidget);
        expect(names, anyElement(contains('MySQL')));
        expect(names, contains('Refresh'));
        expect(names, contains('Create'));
        expect(names, anyElement(startsWith('Target Instance')));

        // 首张数据库卡在三个断点下都必须参与渲染，并保留行内操作。
        expect(find.text('shop'), findsOneWidget);
        expect(names, anyElement(startsWith('shop')));
        expect(names, contains('More'));
        expect(names, contains('Copy'));

        // 列表可滚动：把后段的数据库卡滚进视口后，卡片与操作同样必须命中。
        await tester.drag(find.text('shop'), const Offset(0, -1200));
        await tester.pump();

        expect(tester.takeException(), isNull, reason: '$label 滚动后出现布局异常');
        final scrolledNames = await _tappableNames(tester);
        expect(scrolledNames, anyElement(startsWith('archive')));
        expect(scrolledNames, contains('More'));
      });
    }
  });
}
