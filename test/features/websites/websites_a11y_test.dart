import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/core/config/api_config.dart';
import 'package:onepanel_client/core/platform/platform_capabilities.dart';
import 'package:onepanel_client/core/theme/app_theme.dart';
import 'package:onepanel_client/data/models/common_models.dart';
import 'package:onepanel_client/data/models/website_group_models.dart';
import 'package:onepanel_client/data/models/website_models.dart';
import 'package:onepanel_client/data/repositories/website_repository.dart';
import 'package:onepanel_client/features/websites/pages/websites_page.dart';
import 'package:onepanel_client/features/websites/providers/websites_provider.dart';
import 'package:onepanel_client/features/websites/widgets/website_list_controls_widget.dart';
import 'package:onepanel_client/features/websites/widgets/website_list_item_card_widget.dart';
import 'package:onepanel_client/features/websites/widgets/website_stats_card_widget.dart';
import 'package:onepanel_client/l10n/generated/app_localizations.dart';
import 'package:onepanel_client/shared/shell/controllers/current_server_controller.dart';
import 'package:onepanel_client/shared/widgets/module_search_field.dart';
import 'package:provider/provider.dart';

import '../../support/a11y/page_a11y_probe.dart';

/// 为网站列表提供固定数据的仓库替身。
///
/// 网站列表数据来自 1Panel 接口，widget 用例需要确定的快照才能渲染「有数据」状态，
/// 这里给出与真实返回结构一致的数据，覆盖运行中与已停止两种状态。
class _FixtureWebsiteRepository extends WebsiteRepository {
  _FixtureWebsiteRepository(this.websites, this.groups);

  final List<WebsiteInfo> websites;
  final List<WebsiteGroup> groups;

  @override
  Future<PageResult<WebsiteInfo>> searchWebsites({
    String? name,
    String? type,
    int? websiteGroupId,
    int page = 1,
    int pageSize = 100,
    String order = 'descending',
    String orderBy = 'createdAt',
    bool forceRefresh = false,
  }) async {
    return PageResult<WebsiteInfo>(
      items: websites,
      total: websites.length,
      page: page,
      pageSize: pageSize,
    );
  }

  @override
  Future<List<WebsiteGroup>> listWebsiteGroups({
    bool forceRefresh = false,
  }) async {
    return groups;
  }
}

/// 请求一直未返回的仓库替身，用于渲染「加载中」状态。
class _PendingWebsiteRepository extends WebsiteRepository {
  final Completer<PageResult<WebsiteInfo>> _pending =
      Completer<PageResult<WebsiteInfo>>();

  @override
  Future<PageResult<WebsiteInfo>> searchWebsites({
    String? name,
    String? type,
    int? websiteGroupId,
    int page = 1,
    int pageSize = 100,
    String order = 'descending',
    String orderBy = 'createdAt',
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

const List<WebsiteInfo> _fixtureWebsites = [
  WebsiteInfo(
    id: 1,
    primaryDomain: 'example.com',
    type: 'proxy',
    status: 'running',
    group: 'prod',
    remark: 'gateway',
    webSiteGroupId: 1,
  ),
  WebsiteInfo(
    id: 2,
    primaryDomain: 'blog.example.com',
    type: 'runtime',
    status: 'stopped',
    group: 'prod',
    webSiteGroupId: 1,
  ),
  WebsiteInfo(
    id: 3,
    primaryDomain: 'docs.example.com',
    type: 'static',
    status: 'running',
    group: 'staging',
    webSiteGroupId: 2,
  ),
];

const List<WebsiteGroup> _fixtureGroups = [
  WebsiteGroup(id: 1, name: 'prod'),
  WebsiteGroup(id: 2, name: 'staging'),
];

/// 渲染整页网站列表。
///
/// [loading] 为真时渲染请求未返回的「加载中」状态。[logicalSize] 默认取手机宽度配
/// 足够高的视口：语义树会裁掉滚动视口以外的节点，视口太矮时列表后段的卡片根本不会
/// 进入检查范围，手机宽度又是交互组件排布最紧凑的断点。
Future<void> _pumpWebsites(
  WidgetTester tester, {
  required bool loading,
  Size logicalSize = const Size(390, 1400),
}) async {
  // 列表卡在手机与平板断点渲染行内操作按钮，桌面断点改走右键菜单，
  // 固定移动宿主让断点行为只由视口宽度决定。
  PlatformCapabilities.setTargetPlatformForTest(TargetPlatform.android);
  addTearDown(() => PlatformCapabilities.setTargetPlatformForTest(null));

  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = logicalSize;
  addTearDown(tester.view.reset);

  final WebsitesProvider provider;
  if (loading) {
    provider = WebsitesProvider(repository: _PendingWebsiteRepository());
    unawaited(provider.loadWebsites());
  } else {
    provider = WebsitesProvider(
      repository: _FixtureWebsiteRepository(_fixtureWebsites, _fixtureGroups),
    );
    await provider.loadWebsites();
  }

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
        home: WebsitesPage(provider: provider),
      ),
    ),
  );
  // 加载占位里的骨架屏持续动画，等待全部动画稳定会一直等到超时，
  // 有数据状态还会在首帧后再次触发加载，这里只推进到首帧布局与入场动画结束。
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pump();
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

/// 行内操作菜单的名称以所属站点区分，形如 `Actions for example.com`。
List<String> _rowMenuNames(List<String> names) {
  return names
      .where((name) => name.startsWith('Actions for '))
      .toList(growable: false);
}

void main() {
  group('网站列表语义标签', () {
    testWidgets('有数据状态没有可点击节点缺少语义标签', (tester) async {
      await _pumpWebsites(tester, loading: false);

      final names = await _tappableNames(tester);
      // 断言遍历确实覆盖到了页面上的交互组件，避免违规列表为空时形成假通过。
      expect(names, contains('Refresh'));
      expect(names, contains('Website Templates'));
      expect(names, contains('OpenResty'));
      expect(names, contains('demo-panel'));
      expect(names, contains('Create'));
      expect(names, contains('Select'));
      // 搜索框与两个筛选下拉都是可点击节点，遍历必须覆盖到它们。
      expect(names, contains('Search'));
      expect(names.where((name) => name.startsWith('Group')), hasLength(1));
      expect(
        names.where((name) => name.startsWith('Website type')),
        hasLength(1),
      );
      // 三张列表卡各自带一个行内操作菜单按钮。
      final menuNames = _rowMenuNames(names);
      expect(menuNames, hasLength(3));
      expect(menuNames.toSet(), hasLength(3));
      expect(
        menuNames.toSet(),
        equals(<String>{
          'Actions for example.com',
          'Actions for blog.example.com',
          'Actions for docs.example.com',
        }),
      );
      // 三张列表卡本身也是可点击入口。
      expect(
        names.where((name) => name.startsWith('example.com')),
        hasLength(1),
      );
      expect(
        names.where((name) => name.startsWith('blog.example.com')),
        hasLength(1),
      );
      expect(
        names.where((name) => name.startsWith('docs.example.com')),
        hasLength(1),
      );

      final unlabeled = _violationsOfKind(
        await collectTappableA11yViolations(tester),
        kUnlabeledViolationKind,
      );

      expect(unlabeled, isEmpty, reason: unlabeled.join('\n'));
    });

    testWidgets('加载中状态没有可点击节点缺少语义标签', (tester) async {
      await _pumpWebsites(tester, loading: true);

      final names = await _tappableNames(tester);
      expect(names, contains('Refresh'));
      expect(names, contains('Website Templates'));
      expect(names, contains('OpenResty'));
      expect(names, contains('demo-panel'));
      expect(names, contains('Create'));

      final unlabeled = _violationsOfKind(
        await collectTappableA11yViolations(tester),
        kUnlabeledViolationKind,
      );

      expect(unlabeled, isEmpty, reason: unlabeled.join('\n'));
    });
  });

  group('网站列表触控目标', () {
    testWidgets('有数据状态可点击节点不小于 48x48 逻辑像素', (tester) async {
      await _pumpWebsites(tester, loading: false);

      final names = await _tappableNames(tester);
      expect(names, contains('Refresh'));
      expect(names, contains('Create'));
      // 三张列表卡的菜单按站点名称区分，读屏可以逐一定位。
      final menuNames = _rowMenuNames(names);
      expect(menuNames, hasLength(3));
      expect(menuNames.toSet(), hasLength(3));

      final tooSmall = _violationsOfKind(
        await collectTappableA11yViolations(tester),
        kSmallTapTargetViolationKind,
      );

      expect(tooSmall, isEmpty, reason: tooSmall.join('\n'));
    });

    testWidgets('加载中状态可点击节点不小于 48x48 逻辑像素', (tester) async {
      await _pumpWebsites(tester, loading: true);

      final names = await _tappableNames(tester);
      expect(names, contains('Refresh'));
      expect(names, contains('Create'));

      final tooSmall = _violationsOfKind(
        await collectTappableA11yViolations(tester),
        kSmallTapTargetViolationKind,
      );

      expect(tooSmall, isEmpty, reason: tooSmall.join('\n'));
    });
  });

  group('网站列表三断点布局', () {
    const breakpoints = <(String, Size)>[
      ('手机 390x844', Size(390, 844)),
      ('平板 820x1180', Size(820, 1180)),
      ('桌面 1280x800', Size(1280, 800)),
    ];

    for (final (label, size) in breakpoints) {
      testWidgets('$label 无溢出且列表卡与关键操作可见', (tester) async {
        await _pumpWebsites(tester, loading: false, logicalSize: size);

        expect(tester.takeException(), isNull, reason: '$label 出现布局异常');

        final names = await _tappableNames(tester);

        // 统计卡与筛选区是列表页的固定头部。
        expect(find.byType(WebsitesStatsCard), findsOneWidget);
        expect(find.byType(WebsitesListControls), findsOneWidget);
        expect(find.byType(ModuleSearchField), findsOneWidget);
        expect(find.byTooltip('Refresh'), findsOneWidget);

        // 三张列表卡在三个断点下都必须参与渲染。
        expect(find.byType(WebsiteListItemCard), findsNWidgets(3));

        // 关键操作：建站入口、刷新入口与三张列表卡的点击入口。
        expect(find.text('Create'), findsWidgets);
        expect(names, contains('Create'));
        expect(names, contains('Refresh'));
        expect(
          names.where((name) => name.startsWith('example.com')),
          hasLength(1),
        );
        expect(
          names.where((name) => name.startsWith('blog.example.com')),
          hasLength(1),
        );
        expect(
          names.where((name) => name.startsWith('docs.example.com')),
          hasLength(1),
        );
        // 手机与平板断点在每张卡上渲染行内操作菜单，桌面断点改由右键菜单提供。
        final menuNames = _rowMenuNames(names);
        expect(menuNames, hasLength(size.width >= 1024 ? 0 : 3));
        expect(menuNames.toSet(), hasLength(menuNames.length));
      });
    }
  });
}
