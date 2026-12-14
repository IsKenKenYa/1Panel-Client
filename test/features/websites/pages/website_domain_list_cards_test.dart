import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/core/services/websites/website_domain_service.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/theme/app_theme.dart';
import 'package:onepanel_client/data/models/website_models.dart';
import 'package:onepanel_client/features/websites/pages/website_domain_management_page.dart';
import 'package:onepanel_client/features/websites/pages/website_load_balancer_page.dart';
import 'package:onepanel_client/features/websites/pages/website_redirect_page.dart';
import 'package:onepanel_client/features/websites/providers/website_domain_provider.dart';
import 'package:onepanel_client/l10n/generated/app_localizations.dart';
import 'package:onepanel_client/shared/widgets/app_card.dart';
import 'package:onepanel_client/shared/widgets/app_skeleton.dart';
import 'package:onepanel_client/shared/widgets/operations/module_empty_state_widget.dart';
import 'package:onepanel_client/shared/widgets/operations/module_error_state_widget.dart';
import 'package:onepanel_client/shared/widgets/section_card.dart';

import 'website_config_test_support.dart';

/// 域名管理页数据替身：维持域名列表、SSL 开关与增删结果。
class _FakeWebsiteDomainService extends WebsiteDomainService {
  _FakeWebsiteDomainService({
    List<WebsiteDomain>? domains,
    this.failLoad = false,
    this.failMutation = false,
    this.pending,
  }) : domains = domains ?? <WebsiteDomain>[];

  List<WebsiteDomain> domains;
  bool failLoad;
  bool failMutation;
  final Completer<List<WebsiteDomain>>? pending;
  final List<Map<String, dynamic>> updates = <Map<String, dynamic>>[];
  final List<int> deletedIds = <int>[];

  @override
  Future<List<WebsiteDomain>> fetchDomains(int websiteId) async {
    if (pending != null) {
      return pending!.future;
    }
    if (failLoad) {
      throw Exception('domain load failed');
    }
    return List<WebsiteDomain>.of(domains);
  }

  @override
  Future<void> updateDomain({
    required int id,
    String? domain,
    int? port,
    bool? ssl,
  }) async {
    if (failMutation) {
      throw Exception('domain update failed');
    }
    updates.add(<String, dynamic>{
      'id': id,
      if (domain != null) 'domain': domain,
      if (port != null) 'port': port,
      if (ssl != null) 'ssl': ssl,
    });
    domains = domains
        .map(
          (item) => item.id == id
              ? WebsiteDomain(
                  id: item.id,
                  domain: domain ?? item.domain,
                  websiteId: item.websiteId,
                  ssl: ssl ?? item.ssl,
                  port: port ?? item.port,
                )
              : item,
        )
        .toList(growable: false);
  }

  @override
  Future<void> deleteDomain(int id) async {
    deletedIds.add(id);
    domains = domains.where((item) => item.id != id).toList(growable: false);
  }
}

/// 上游 `/websites/{id}/lbs` 的真实返回结构：每项是一个命名 upstream，
/// 内含 `name`、`algorithm`、`servers[]` 与 `content`。
const List<Map<String, dynamic>> _loadBalancerEntries = <Map<String, dynamic>>[
  <String, dynamic>{
    'name': 'app_upstream',
    'algorithm': 'ip_hash',
    'servers': <Map<String, dynamic>>[
      <String, dynamic>{
        'server': '10.0.0.1:8080',
        'weight': 5,
        'maxFails': 3,
        'failTimeout': 30,
        'failTimeoutUnit': 's',
        'maxConns': 0,
        'flag': '',
      },
      <String, dynamic>{
        'server': '10.0.0.2:8080',
        'weight': 0,
        'maxFails': 0,
        'failTimeout': 0,
        'failTimeoutUnit': 's',
        'maxConns': 0,
        'flag': '',
      },
    ],
    'content': 'upstream app_upstream {\n    server 10.0.0.1:8080 weight=5;\n}',
  },
  <String, dynamic>{
    'name': 'api_upstream',
    'algorithm': 'least_conn',
    'servers': <Map<String, dynamic>>[
      <String, dynamic>{
        'server': '10.0.0.3:8080',
        'weight': 0,
        'maxFails': 10,
        'maxConns': 20,
        'failTimeout': 0,
        'failTimeoutUnit': 's',
        'flag': 'backup',
      },
    ],
    'content': '',
  },
];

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
  group('负载均衡页列表卡', () {
    testWidgets('加载中显示骨架屏', (tester) async {
      final pending = Completer<List<Map<String, dynamic>>>();
      await _pumpPage(
        tester,
        WebsiteLoadBalancerPage(
          websiteId: 1,
          displayName: 'demo',
          repository: FakeWebsiteConfigRepository(
            pendingLoadBalancers: pending,
          ),
        ),
        settle: false,
      );

      expect(find.byType(AppSkeletonList), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byType(AppCard), findsNothing);
    });

    testWidgets('有数据时按上游结构渲染名称、算法与服务器摘要', (tester) async {
      await _pumpPage(
        tester,
        WebsiteLoadBalancerPage(
          websiteId: 1,
          displayName: 'demo',
          repository: FakeWebsiteConfigRepository(
            loadBalancers: _loadBalancerEntries,
          ),
        ),
      );

      expect(find.byType(AppCard), findsNWidgets(2));
      expect(find.byType(Card), findsNWidgets(2), reason: '卡片只由 AppCard 提供');
      expect(find.text('demo - Load Balancer'), findsOneWidget);
      expect(find.text('app_upstream'), findsOneWidget);
      expect(find.text('api_upstream'), findsOneWidget);
      expect(find.text('Algorithm: IP hash'), findsOneWidget);
      expect(find.text('Algorithm: Least connections'), findsOneWidget);
      expect(find.text('10.0.0.2:8080'), findsOneWidget);
      expect(
        find.text(
          '10.0.0.1:8080 · Weight: 5 · Fail timeout: 30 s · Max fails: 3',
        ),
        findsOneWidget,
      );
      expect(
        find.text('10.0.0.2:8080'),
        findsOneWidget,
        reason: '权重、失败次数与超时均为 0 时只显示地址',
      );
      expect(
        find.text(
          '10.0.0.3:8080 · Max fails: 10 · Max connections: 20 · '
          'Status strategy: Backup',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('Weight: 0'), findsNothing);
      expect(find.textContaining('Max fails: 0'), findsNothing);
      expect(find.textContaining('Fail timeout: 0'), findsNothing);
      expect(find.textContaining('Max Fails'), findsNothing);
      expect(find.textContaining('Fail Timeout'), findsNothing);
      expect(find.byTooltip('Actions for app_upstream'), findsOneWidget);
      expect(find.byTooltip('Actions for api_upstream'), findsOneWidget);

      final badges = tester
          .widgetList<SectionEntryIconBadge>(
            find.byType(SectionEntryIconBadge),
          )
          .toList(growable: false);
      expect(
        badges.map((badge) => badge.icon).toList(),
        <IconData>[Icons.balance_outlined, Icons.balance_outlined],
      );
      expect(
        badges.map((badge) => badge.color).toList(),
        <Color>[AppDesignTokens.accentBlue, AppDesignTokens.accentBlue],
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('算法与服务器摘要随语言切换为中文', (tester) async {
      await _pumpPage(
        tester,
        WebsiteLoadBalancerPage(
          websiteId: 1,
          displayName: 'demo',
          repository: FakeWebsiteConfigRepository(
            loadBalancers: _loadBalancerEntries,
          ),
        ),
        locale: const Locale('zh'),
      );

      expect(find.text('调度算法: IP 哈希'), findsOneWidget);
      expect(find.text('调度算法: 最少连接'), findsOneWidget);
      expect(
        find.text('10.0.0.1:8080 · 权重: 5 · 失败超时: 30 s · 最大失败次数: 3'),
        findsOneWidget,
      );
      expect(
        find.text(
          '10.0.0.3:8080 · 最大失败次数: 10 · 最大连接数: 20 · 状态策略: 备用',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('Max fails'), findsNothing);
      expect(find.textContaining('Fail timeout'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('未知调度算法回落默认文案，不显示原始取值', (tester) async {
      final repository = FakeWebsiteConfigRepository(
        loadBalancers: <Map<String, dynamic>>[
          <String, dynamic>{
            'name': 'custom_upstream',
            'algorithm': 'custom_algo',
            'servers': <Map<String, dynamic>>[
              <String, dynamic>{'server': '10.0.0.9:8080'},
            ],
            'content': '',
          },
        ],
      );
      await _pumpPage(
        tester,
        WebsiteLoadBalancerPage(
          websiteId: 1,
          displayName: 'demo',
          repository: repository,
        ),
      );

      expect(find.text('Algorithm: Default'), findsOneWidget);
      expect(find.textContaining('custom_algo'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('390dp 窄屏下服务器摘要允许两行展示', (tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      final repository = FakeWebsiteConfigRepository(
        loadBalancers: <Map<String, dynamic>>[
          <String, dynamic>{
            'name': 'app_upstream',
            'algorithm': 'ip_hash',
            'servers': <Map<String, dynamic>>[
              <String, dynamic>{
                'server': '10.0.0.1:8080',
                'weight': 5,
                'maxFails': 3,
                'failTimeout': 30,
                'failTimeoutUnit': 's',
                'maxConns': 20,
                'flag': 'backup',
              },
            ],
            'content': '',
          },
        ],
      );
      await _pumpPage(
        tester,
        WebsiteLoadBalancerPage(
          websiteId: 1,
          displayName: 'demo',
          repository: repository,
        ),
      );

      final summary = tester.widget<Text>(
        find.textContaining('10.0.0.1:8080'),
      );
      expect(summary.maxLines, 2, reason: '窄屏下摘要换行为两行，避免单行截断');
      expect(summary.overflow, TextOverflow.ellipsis);
      expect(summary.data, contains('Weight: 5'));
      expect(summary.data, contains('Fail timeout: 30 s'));
      expect(summary.data, contains('Status strategy: Backup'));
      expect(tester.takeException(), isNull);
    });

    testWidgets('空列表使用标准空态组件', (tester) async {
      await _pumpPage(
        tester,
        WebsiteLoadBalancerPage(
          websiteId: 1,
          displayName: 'demo',
          repository: FakeWebsiteConfigRepository(),
        ),
      );

      expect(find.byType(ModuleEmptyStateWidget), findsOneWidget);
      expect(find.text('No load balancers'), findsOneWidget);
      expect(find.byType(AppCard), findsNothing);
    });

    testWidgets('加载失败使用标准错误态并可重试', (tester) async {
      final repository = FakeWebsiteConfigRepository(
        loadBalancers: _loadBalancerEntries,
        failLoad: true,
      );
      await _pumpPage(
        tester,
        WebsiteLoadBalancerPage(
          websiteId: 1,
          displayName: 'demo',
          repository: repository,
        ),
      );

      expect(find.byType(ModuleErrorStateWidget), findsOneWidget);
      expect(find.text('Failed to load'), findsOneWidget);
      expect(find.textContaining('load balancer load failed'), findsOneWidget);
      expect(find.byType(AppCard), findsNothing);

      repository.failLoad = false;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();

      expect(find.byType(ModuleErrorStateWidget), findsNothing);
      expect(find.byType(AppCard), findsNWidgets(2));
      expect(tester.takeException(), isNull);
    });

    testWidgets('行标识菜单经确认后按 websiteID 与 name 删除上游', (tester) async {
      final repository = FakeWebsiteConfigRepository(
        loadBalancers: _loadBalancerEntries,
      );
      await _pumpPage(
        tester,
        WebsiteLoadBalancerPage(
          websiteId: 1,
          displayName: 'demo',
          repository: repository,
        ),
      );

      await tester.tap(find.byTooltip('Actions for app_upstream'));
      await tester.pumpAndSettle();
      expect(find.text('Delete'), findsOneWidget);
      expect(find.byType(ListTile), findsNothing);

      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(find.text('Confirm Deletion'), findsOneWidget);
      expect(find.text('This action cannot be undone.'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pumpAndSettle();

      expect(repository.deletedBalancers, <Map<String, dynamic>>[
        <String, dynamic>{'websiteID': 1, 'name': 'app_upstream'},
      ]);
      expect(find.byType(AppCard), findsOneWidget);
      expect(find.text('app_upstream'), findsNothing);
      expect(find.text('api_upstream'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('取消删除确认不发送请求', (tester) async {
      final repository = FakeWebsiteConfigRepository(
        loadBalancers: _loadBalancerEntries,
      );
      await _pumpPage(
        tester,
        WebsiteLoadBalancerPage(
          websiteId: 1,
          displayName: 'demo',
          repository: repository,
        ),
      );

      await tester.tap(find.byTooltip('Actions for api_upstream'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(find.text('Confirm Deletion'), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(repository.deletedBalancers, isEmpty);
      expect(find.byType(AppCard), findsNWidgets(2));
      expect(tester.takeException(), isNull);
    });

    testWidgets('悬浮按钮创建负载均衡并提交上游请求体', (tester) async {
      final repository = FakeWebsiteConfigRepository();
      await _pumpPage(
        tester,
        WebsiteLoadBalancerPage(
          websiteId: 1,
          displayName: 'demo',
          repository: repository,
        ),
      );

      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('New Load Balancer'),
        ),
        findsOneWidget,
      );
      expect(
        find.byType(TextField),
        findsNWidgets(6),
        reason: '名称、地址、权重、失败次数、连接数、超时',
      );

      await tester.enterText(find.byType(TextField).at(0), 'web_upstream');
      await tester.enterText(find.byType(TextField).at(1), '10.0.0.1:8080');
      await tester.enterText(find.byType(TextField).at(2), '5');
      await tester.enterText(find.byType(TextField).at(3), '3');
      await tester.enterText(find.byType(TextField).at(4), '20');
      await tester.enterText(find.byType(TextField).at(5), '30');
      await tester.tap(find.widgetWithText(FilledButton, 'Confirm'));
      await tester.pumpAndSettle();

      final write = repository.lbWrites.single;
      expect(write['action'], 'create');
      expect(write['websiteID'], 1);
      expect(write['name'], 'web_upstream');
      expect(write['algorithm'], 'default');
      expect(write['servers'], <Map<String, dynamic>>[
        <String, dynamic>{
          'server': '10.0.0.1:8080',
          'weight': 5,
          'maxFails': 3,
          'maxConns': 20,
          'failTimeout': 30,
          'failTimeoutUnit': 's',
          'flag': '',
        },
      ]);
      expect(find.text('web_upstream'), findsOneWidget);
      expect(find.textContaining('Weight: 5'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('负载均衡表单校验必填、范围与重复地址', (tester) async {
      tester.view.physicalSize = const Size(1200, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final repository = FakeWebsiteConfigRepository();
      await _pumpPage(
        tester,
        WebsiteLoadBalancerPage(
          websiteId: 1,
          displayName: 'demo',
          repository: repository,
        ),
      );

      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Confirm'));
      await tester.pumpAndSettle();
      expect(find.text('Enter a name.'), findsOneWidget);
      expect(find.text('Enter a server address.'), findsOneWidget);
      expect(repository.lbWrites, isEmpty);

      await tester.enterText(find.byType(TextField).at(0), 'web_upstream');
      await tester.enterText(find.byType(TextField).at(1), '10.0.0.1:8080');
      await tester.enterText(find.byType(TextField).at(2), '101');
      await tester.tap(find.widgetWithText(FilledButton, 'Confirm'));
      await tester.pumpAndSettle();
      expect(find.text('Weight must be between 0 and 100.'), findsOneWidget);
      expect(repository.lbWrites, isEmpty);

      await tester.enterText(find.byType(TextField).at(2), '5');
      await tester.tap(find.widgetWithText(OutlinedButton, 'Add server'));
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsNWidgets(11));
      await tester.enterText(find.byType(TextField).at(6), '10.0.0.1:8080');
      await tester.tap(find.widgetWithText(FilledButton, 'Confirm'));
      await tester.pumpAndSettle();
      expect(
        find.text('Server addresses must be unique.'),
        findsOneWidget,
      );
      expect(repository.lbWrites, isEmpty);
      expect(tester.takeException(), isNull);
    });

    testWidgets('新增与删除服务器条目，ip_hash 下清除备份策略', (tester) async {
      tester.view.physicalSize = const Size(1200, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final repository = FakeWebsiteConfigRepository();
      await _pumpPage(
        tester,
        WebsiteLoadBalancerPage(
          websiteId: 1,
          displayName: 'demo',
          repository: repository,
        ),
      );

      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(OutlinedButton, 'Add server'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Remove server'), findsNWidgets(2));
      await tester.tap(find.byTooltip('Remove server').last);
      await tester.pumpAndSettle();
      expect(find.byTooltip('Remove server'), findsNothing);

      await tester.enterText(find.byType(TextField).at(0), 'web_upstream');
      await tester.enterText(find.byType(TextField).at(1), '10.0.0.2:8080');
      final flagDropdown = find.byType(DropdownButtonFormField<String>).at(1);
      await tester.tap(flagDropdown);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Backup').last);
      await tester.pumpAndSettle();
      expect(find.text('Backup'), findsOneWidget);

      final algorithmDropdown =
          find.byType(DropdownButtonFormField<String>).first;
      await tester.tap(algorithmDropdown);
      await tester.pumpAndSettle();
      await tester.tap(find.text('IP hash').last);
      await tester.pumpAndSettle();
      expect(
        find.text('Backup'),
        findsNothing,
        reason: 'ip_hash 下备份策略不可选，旧值被清除',
      );

      await tester.tap(find.widgetWithText(FilledButton, 'Confirm'));
      await tester.pumpAndSettle();
      final write = repository.lbWrites.single;
      expect(write['algorithm'], 'ip_hash');
      final servers = write['servers'] as List<dynamic>;
      expect(servers, hasLength(1));
      expect(
        (servers.single as Map<String, dynamic>)['flag'],
        '',
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('编辑菜单打开表单，名称固定且提交更新请求', (tester) async {
      final repository = FakeWebsiteConfigRepository(
        loadBalancers: _loadBalancerEntries,
      );
      await _pumpPage(
        tester,
        WebsiteLoadBalancerPage(
          websiteId: 1,
          displayName: 'demo',
          repository: repository,
        ),
      );

      await tester.tap(find.byTooltip('Actions for app_upstream'));
      await tester.pumpAndSettle();
      expect(find.text('Edit'), findsOneWidget);
      expect(find.text('Source file'), findsOneWidget);
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Edit Load Balancer'),
        ),
        findsOneWidget,
      );
      final nameField = tester.widget<TextField>(find.byType(TextField).at(0));
      expect(nameField.enabled, isFalse);
      expect(nameField.controller?.text, 'app_upstream');
      expect(
        tester.widget<TextField>(find.byType(TextField).at(2)).controller?.text,
        '5',
      );

      await tester.enterText(find.byType(TextField).at(2), '8');
      await tester.tap(find.widgetWithText(FilledButton, 'Confirm'));
      await tester.pumpAndSettle();

      final write = repository.lbWrites.single;
      expect(write['action'], 'update');
      expect(write['websiteID'], 1);
      expect(write['name'], 'app_upstream');
      expect(write['algorithm'], 'ip_hash');
      final servers = write['servers'] as List<dynamic>;
      expect((servers.first as Map<String, dynamic>)['weight'], 8);
      expect(find.textContaining('Weight: 8'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('源文件菜单打开原文编辑并保存', (tester) async {
      final repository = FakeWebsiteConfigRepository(
        loadBalancers: _loadBalancerEntries,
      );
      await _pumpPage(
        tester,
        WebsiteLoadBalancerPage(
          websiteId: 1,
          displayName: 'demo',
          repository: repository,
        ),
      );

      await tester.tap(find.byTooltip('Actions for app_upstream'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Source file'));
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller?.text,
        contains('upstream app_upstream'),
      );

      await tester.enterText(
        find.byType(TextField),
        'upstream app_upstream {\n    server 10.0.0.1:8080 weight=8;\n}',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();

      final write = repository.lbWrites.single;
      expect(write['action'], 'file');
      expect(write['websiteID'], 1);
      expect(write['name'], 'app_upstream');
      expect(write['content'], contains('weight=8'));
      expect(tester.takeException(), isNull);
    });
  });

  group('重定向页列表卡', () {
    testWidgets('加载中显示骨架屏', (tester) async {
      final pending = Completer<List<Map<String, dynamic>>>();
      await _pumpPage(
        tester,
        WebsiteRedirectPage(
          websiteId: 1,
          displayName: 'demo',
          repository: FakeWebsiteConfigRepository(
            pendingRedirectRules: pending,
          ),
        ),
        settle: false,
      );

      expect(find.byType(AppSkeletonList), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byType(AppCard), findsNothing);
    });

    testWidgets('有数据时用 AppCard 按上游结构渲染名称、来源与目标地址', (tester) async {
      await _pumpPage(
        tester,
        WebsiteRedirectPage(
          websiteId: 1,
          displayName: 'demo',
          repository: FakeWebsiteConfigRepository(
            redirectRules: kRedirectEntries,
          ),
        ),
      );

      expect(find.byType(AppCard), findsNWidgets(2));
      expect(find.byType(Card), findsNWidgets(2), reason: '卡片只由 AppCard 提供');
      expect(find.text('old-domain'), findsOneWidget);
      expect(
        find.text('old.example.com -> https://example.com/new (301)'),
        findsOneWidget,
      );
      expect(find.text('blog-path'), findsOneWidget);
      expect(
        find.text('/blog -> https://example.com/news (302)'),
        findsOneWidget,
      );
      expect(find.byTooltip('Actions for old-domain'), findsOneWidget);
      expect(find.byTooltip('Actions for blog-path'), findsOneWidget);

      final badges = tester
          .widgetList<SectionEntryIconBadge>(
            find.byType(SectionEntryIconBadge),
          )
          .toList(growable: false);
      expect(
        badges.map((badge) => badge.icon).toList(),
        <IconData>[Icons.alt_route_outlined, Icons.alt_route_outlined],
      );
      expect(
        badges.map((badge) => badge.color).toList(),
        <Color>[AppDesignTokens.accentCyan, AppDesignTokens.accentCyan],
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('空列表使用标准空态组件', (tester) async {
      await _pumpPage(
        tester,
        WebsiteRedirectPage(
          websiteId: 1,
          displayName: 'demo',
          repository: FakeWebsiteConfigRepository(),
        ),
      );

      expect(find.byType(ModuleEmptyStateWidget), findsOneWidget);
      expect(find.text('No redirect rules'), findsOneWidget);
      expect(find.byType(AppCard), findsNothing);
    });

    testWidgets('加载失败使用标准错误态并可重试', (tester) async {
      final repository = FakeWebsiteConfigRepository(
        redirectRules: kRedirectEntries,
        failLoad: true,
      );
      await _pumpPage(
        tester,
        WebsiteRedirectPage(
          websiteId: 1,
          displayName: 'demo',
          repository: repository,
        ),
      );

      expect(find.byType(ModuleErrorStateWidget), findsOneWidget);
      expect(find.text('Failed to load'), findsOneWidget);
      expect(find.textContaining('redirect load failed'), findsOneWidget);

      repository.failLoad = false;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();

      expect(find.byType(ModuleErrorStateWidget), findsNothing);
      expect(find.byType(AppCard), findsNWidgets(2));
      expect(tester.takeException(), isNull);
    });

    testWidgets('删除菜单打开确认弹窗，确认后调用删除并刷新', (tester) async {
      final repository = FakeWebsiteConfigRepository(
        redirectRules: kRedirectEntries,
      );
      await _pumpPage(
        tester,
        WebsiteRedirectPage(
          websiteId: 1,
          displayName: 'demo',
          repository: repository,
        ),
      );

      await tester.tap(find.byTooltip('Actions for old-domain'));
      await tester.pumpAndSettle();
      expect(find.text('Edit'), findsOneWidget);
      expect(find.text('Delete'), findsOneWidget);
      expect(find.byType(ListTile), findsNothing);
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();

      expect(find.text('Delete redirect'), findsOneWidget);
      expect(find.text('Delete redirect old-domain?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pumpAndSettle();

      final deleteRequest = repository.redirectUpdates.single;
      expect(deleteRequest['websiteID'], 1);
      expect(deleteRequest['operate'], 'delete');
      expect(deleteRequest['name'], 'old-domain');
      expect(deleteRequest['type'], 'domain');
      expect(deleteRequest['domains'], <String>['old.example.com']);
      expect(find.byType(AppCard), findsOneWidget);
      expect(find.text('old-domain'), findsNothing);
      expect(find.text('blog-path'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('取消确认弹窗不删除规则', (tester) async {
      final repository = FakeWebsiteConfigRepository(
        redirectRules: kRedirectEntries,
      );
      await _pumpPage(
        tester,
        WebsiteRedirectPage(
          websiteId: 1,
          displayName: 'demo',
          repository: repository,
        ),
      );

      await tester.tap(find.byTooltip('Actions for blog-path'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(find.text('Delete redirect'), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(repository.redirectUpdates, isEmpty);
      expect(find.byType(AppCard), findsNWidgets(2));
      expect(tester.takeException(), isNull);
    });

    testWidgets('悬浮按钮创建域名重定向并提交上游请求体', (tester) async {
      final repository = FakeWebsiteConfigRepository();
      await _pumpPage(
        tester,
        WebsiteRedirectPage(
          websiteId: 1,
          displayName: 'demo',
          repository: repository,
        ),
      );

      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Add Redirect'),
        ),
        findsOneWidget,
      );
      expect(find.byType(TextField), findsNWidgets(3));

      await tester.enterText(find.byType(TextField).at(0), 'new-domain');
      await tester.enterText(
        find.byType(TextField).at(1),
        'new.example.com\nnew2.example.com',
      );
      await tester.enterText(
        find.byType(TextField).at(2),
        'https://example.com/new',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Confirm'));
      await tester.pumpAndSettle();

      final request = repository.redirectUpdates.single;
      expect(request['websiteID'], 1);
      expect(request['operate'], 'create');
      expect(request['name'], 'new-domain');
      expect(request['type'], 'domain');
      expect(request['redirect'], '301');
      expect(
        request['domains'],
        <String>['new.example.com', 'new2.example.com'],
      );
      expect(request['target'], 'https://example.com/new');
      expect(request['keepPath'], isTrue);
      expect(find.text('new-domain'), findsOneWidget);
      expect(
        find.textContaining('new.example.com, new2.example.com'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('重定向表单校验必填项并保留输入', (tester) async {
      final repository = FakeWebsiteConfigRepository();
      await _pumpPage(
        tester,
        WebsiteRedirectPage(
          websiteId: 1,
          displayName: 'demo',
          repository: repository,
        ),
      );

      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).at(2), '');
      await tester.tap(find.widgetWithText(FilledButton, 'Confirm'));
      await tester.pumpAndSettle();

      expect(find.text('Name is required.'), findsOneWidget);
      expect(find.text('At least one domain is required.'), findsOneWidget);
      expect(find.text('Target URL is required.'), findsOneWidget);
      expect(repository.redirectUpdates, isEmpty);

      await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('编辑菜单打开表单，名称与类型固定并可保存', (tester) async {
      final repository = FakeWebsiteConfigRepository(
        redirectRules: kRedirectEntries,
      );
      await _pumpPage(
        tester,
        WebsiteRedirectPage(
          websiteId: 1,
          displayName: 'demo',
          repository: repository,
        ),
      );

      await tester.tap(find.byTooltip('Actions for old-domain'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      expect(find.text('Edit Redirect'), findsOneWidget);
      final nameField = tester.widget<TextField>(find.byType(TextField).at(0));
      expect(nameField.enabled, isFalse);
      expect(nameField.controller?.text, 'old-domain');

      await tester.enterText(
        find.byType(TextField).at(2),
        'https://example.com/changed',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Confirm'));
      await tester.pumpAndSettle();

      final request = repository.redirectUpdates.single;
      expect(request['operate'], 'edit');
      expect(request['name'], 'old-domain');
      expect(request['type'], 'domain');
      expect(request['target'], 'https://example.com/changed');
      expect(
        find.textContaining('https://example.com/changed'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('404 类型自动使用 404 名称并支持站点根路径开关', (tester) async {
      final repository = FakeWebsiteConfigRepository();
      await _pumpPage(
        tester,
        WebsiteRedirectPage(
          websiteId: 1,
          displayName: 'demo',
          repository: repository,
        ),
      );

      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(DropdownButtonFormField<String>).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('404').last);
      await tester.pumpAndSettle();

      final nameField = tester.widget<TextField>(find.byType(TextField).at(0));
      expect(nameField.controller?.text, '404');
      expect(nameField.enabled, isFalse);
      expect(find.byType(TextField), findsNWidgets(2));
      expect(find.text('Redirect site root to this rule'), findsOneWidget);
      await tester.tap(find.byType(SwitchListTile));
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(FilledButton, 'Confirm'));
      await tester.pumpAndSettle();

      final request = repository.redirectUpdates.single;
      expect(request['name'], '404');
      expect(request['type'], '404');
      expect(request['redirectRoot'], isTrue);
      expect(request.containsKey('domains'), isFalse);
      expect(request.containsKey('path'), isFalse);
      expect(tester.takeException(), isNull);
    });

    testWidgets('已启用规则可经确认停用并刷新菜单', (tester) async {
      final repository = FakeWebsiteConfigRepository(
        redirectRules: kRedirectEntries,
      );
      await _pumpPage(
        tester,
        WebsiteRedirectPage(
          websiteId: 1,
          displayName: 'demo',
          repository: repository,
        ),
      );

      await tester.tap(find.byTooltip('Actions for old-domain'));
      await tester.pumpAndSettle();
      expect(find.text('Source file'), findsOneWidget);
      expect(find.text('Disable'), findsOneWidget);
      await tester.tap(find.text('Disable'));
      await tester.pumpAndSettle();
      expect(find.text('Disable redirect'), findsOneWidget);
      expect(find.text('Disable redirect old-domain?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Disable'));
      await tester.pumpAndSettle();

      final update = repository.redirectUpdates.single;
      expect(update['websiteID'], 1);
      expect(update['operate'], 'disable');
      expect(update['enable'], isFalse);
      expect(update['name'], 'old-domain');

      await tester.tap(find.byTooltip('Actions for old-domain'));
      await tester.pumpAndSettle();
      expect(find.text('Enable'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('停用规则禁用编辑与源文件，可经确认启用', (tester) async {
      final repository = FakeWebsiteConfigRepository(
        redirectRules: <Map<String, dynamic>>[
          <String, dynamic>{...kRedirectEntries[0], 'enable': false},
          kRedirectEntries[1],
        ],
      );
      await _pumpPage(
        tester,
        WebsiteRedirectPage(
          websiteId: 1,
          displayName: 'demo',
          repository: repository,
        ),
      );

      await tester.tap(find.byTooltip('Actions for old-domain'));
      await tester.pumpAndSettle();
      final disabledItems = tester
          .widgetList<PopupMenuItem<dynamic>>(
            find.byWidgetPredicate(
              (widget) => widget is PopupMenuItem<dynamic>,
            ),
          )
          .where((item) => !item.enabled)
          .toList(growable: false);
      expect(
        disabledItems,
        hasLength(2),
        reason: '停用规则的编辑与源文件入口不可用',
      );
      expect(find.text('Enable'), findsOneWidget);

      await tester.tap(find.text('Enable'));
      await tester.pumpAndSettle();
      expect(find.text('Enable redirect'), findsOneWidget);
      expect(find.text('Enable redirect old-domain?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Enable'));
      await tester.pumpAndSettle();

      final update = repository.redirectUpdates.single;
      expect(update['operate'], 'enable');
      expect(update['enable'], isTrue);
      expect(update['name'], 'old-domain');

      await tester.tap(find.byTooltip('Actions for old-domain'));
      await tester.pumpAndSettle();
      final enabledItems = tester
          .widgetList<PopupMenuItem<dynamic>>(
            find.byWidgetPredicate(
              (widget) => widget is PopupMenuItem<dynamic>,
            ),
          )
          .where((item) => !item.enabled)
          .toList(growable: false);
      expect(enabledItems, isEmpty, reason: '启用后编辑与源文件入口恢复');
      expect(tester.takeException(), isNull);
    });

    testWidgets('源文件菜单打开原文编辑并保存', (tester) async {
      final repository = FakeWebsiteConfigRepository(
        redirectRules: kRedirectEntries,
      );
      await _pumpPage(
        tester,
        WebsiteRedirectPage(
          websiteId: 1,
          displayName: 'demo',
          repository: repository,
        ),
      );

      await tester.tap(find.byTooltip('Actions for old-domain'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Source file'));
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller?.text,
        contains('return 301 https://example.com/new;'),
      );

      await tester.enterText(
        find.byType(TextField),
        'return 302 https://example.com/changed;',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();

      final write = repository.redirectFileWrites.single;
      expect(write['websiteID'], 1);
      expect(write['name'], 'old-domain');
      expect(write['content'], 'return 302 https://example.com/changed;');
      expect(tester.takeException(), isNull);
    });
  });

  group('域名管理页列表卡', () {
    testWidgets('加载中显示骨架屏', (tester) async {
      final pending = Completer<List<WebsiteDomain>>();
      final provider = WebsiteDomainProvider(
        websiteId: 1,
        service: _FakeWebsiteDomainService(pending: pending),
      );
      unawaited(provider.loadDomains());

      await _pumpPage(
        tester,
        WebsiteDomainManagementPage(websiteId: 1, provider: provider),
        settle: false,
      );

      expect(find.byType(AppSkeletonList), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byType(AppCard), findsNothing);
    });

    testWidgets('有数据时用 AppCard 渲染端口、主域名标记与行标识菜单', (tester) async {
      final provider = WebsiteDomainProvider(
        websiteId: 1,
        service: _FakeWebsiteDomainService(domains: kDomainEntries),
      );
      await provider.loadDomains();
      await _pumpPage(
        tester,
        WebsiteDomainManagementPage(
          websiteId: 1,
          primaryDomain: 'example.com',
          provider: provider,
        ),
      );

      expect(find.byType(AppCard), findsNWidgets(2));
      expect(find.byType(Card), findsNWidgets(2), reason: '卡片只由 AppCard 提供');
      expect(find.text('Domains'), findsOneWidget);
      expect(find.text('example.com'), findsOneWidget);
      expect(find.text('api.example.com'), findsOneWidget);
      expect(find.text('Port: 80'), findsOneWidget);
      expect(find.text('Port: 443'), findsOneWidget);
      expect(find.text('Primary domain'), findsOneWidget);
      expect(find.byType(Switch), findsNWidgets(2));
      expect(find.byTooltip('Actions for example.com'), findsOneWidget);
      expect(find.byTooltip('Actions for api.example.com'), findsOneWidget);

      final badges = tester
          .widgetList<SectionEntryIconBadge>(
            find.byType(SectionEntryIconBadge),
          )
          .toList(growable: false);
      expect(
        badges.map((badge) => badge.icon).toList(),
        <IconData>[Icons.language_outlined, Icons.language_outlined],
      );
      expect(
        badges.map((badge) => badge.color).toList(),
        <Color>[AppDesignTokens.accentTeal, AppDesignTokens.accentTeal],
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('空列表使用标准空态组件', (tester) async {
      final provider = WebsiteDomainProvider(
        websiteId: 1,
        service: _FakeWebsiteDomainService(),
      );
      await provider.loadDomains();
      await _pumpPage(
        tester,
        WebsiteDomainManagementPage(websiteId: 1, provider: provider),
      );

      expect(find.byType(ModuleEmptyStateWidget), findsOneWidget);
      expect(find.text('No domains'), findsOneWidget);
      expect(find.byType(AppCard), findsNothing);
      expect(find.byType(FloatingActionButton), findsOneWidget);
    });

    testWidgets('加载失败使用标准错误态并可重试', (tester) async {
      final service = _FakeWebsiteDomainService(
        domains: kDomainEntries,
        failLoad: true,
      );
      final provider = WebsiteDomainProvider(websiteId: 1, service: service);
      await provider.loadDomains();
      await _pumpPage(
        tester,
        WebsiteDomainManagementPage(websiteId: 1, provider: provider),
      );

      expect(find.byType(ModuleErrorStateWidget), findsOneWidget);
      expect(find.text('Failed to load'), findsOneWidget);
      expect(find.textContaining('domain load failed'), findsOneWidget);
      expect(find.byType(AppCard), findsNothing);

      service.failLoad = false;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();

      expect(find.byType(ModuleErrorStateWidget), findsNothing);
      expect(find.byType(AppCard), findsNWidgets(2));
      expect(tester.takeException(), isNull);
    });

    testWidgets('切换 SSL 开关调用服务并刷新状态', (tester) async {
      final service = _FakeWebsiteDomainService(domains: kDomainEntries);
      final provider = WebsiteDomainProvider(websiteId: 1, service: service);
      await provider.loadDomains();
      await _pumpPage(
        tester,
        WebsiteDomainManagementPage(websiteId: 1, provider: provider),
      );

      final initial = tester
          .widgetList<Switch>(find.byType(Switch))
          .map((item) => item.value)
          .toList(growable: false);
      expect(initial, <bool>[false, true]);

      await tester.tap(find.byType(Switch).first);
      await tester.pumpAndSettle();

      expect(service.updates, <Map<String, dynamic>>[
        <String, dynamic>{'id': 1, 'ssl': true},
      ]);
      final updated = tester
          .widgetList<Switch>(find.byType(Switch))
          .map((item) => item.value)
          .toList(growable: false);
      expect(updated, <bool>[true, true]);
      expect(tester.takeException(), isNull);
    });

    testWidgets('已有域名时切换 SSL 失败仍显示错误 Toast 并保留列表', (tester) async {
      final service = _FakeWebsiteDomainService(
        domains: kDomainEntries,
        failMutation: true,
      );
      final provider = WebsiteDomainProvider(websiteId: 1, service: service);
      await provider.loadDomains();
      await _pumpPage(
        tester,
        WebsiteDomainManagementPage(websiteId: 1, provider: provider),
      );

      await tester.tap(find.byType(Switch).first);
      await tester.pumpAndSettle();

      expect(provider.error, isNotNull);
      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.textContaining('domain update failed'), findsOneWidget);
      expect(find.byType(AppCard), findsNWidgets(2));
      expect(find.byType(ModuleErrorStateWidget), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('编辑菜单打开编辑表单，删除菜单确认后删除并刷新', (tester) async {
      final service = _FakeWebsiteDomainService(domains: kDomainEntries);
      final provider = WebsiteDomainProvider(websiteId: 1, service: service);
      await provider.loadDomains();
      await _pumpPage(
        tester,
        WebsiteDomainManagementPage(websiteId: 1, provider: provider),
      );

      await tester.tap(find.byTooltip('Actions for api.example.com'));
      await tester.pumpAndSettle();
      expect(find.text('Edit'), findsOneWidget);
      expect(find.text('Delete'), findsOneWidget);
      expect(find.byType(ListTile), findsNothing);

      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.text('Edit domain'), findsOneWidget);
      final fields = tester
          .widgetList<TextField>(find.byType(TextField))
          .toList(growable: false);
      expect(fields, hasLength(2));
      expect(fields.first.controller?.text, 'api.example.com');
      expect(fields.last.controller?.text, '443');

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);

      await tester.tap(find.byTooltip('Actions for example.com'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(find.text('Delete website'), findsOneWidget);
      expect(find.text('Delete domain example.com?'), findsOneWidget);

      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pumpAndSettle();

      expect(service.deletedIds, <int>[1]);
      expect(find.byType(AppCard), findsOneWidget);
      expect(find.text('example.com'), findsNothing);
      expect(find.text('api.example.com'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('悬浮按钮保留新增域名表单', (tester) async {
      final provider = WebsiteDomainProvider(
        websiteId: 1,
        service: _FakeWebsiteDomainService(domains: kDomainEntries),
      );
      await provider.loadDomains();
      await _pumpPage(
        tester,
        WebsiteDomainManagementPage(websiteId: 1, provider: provider),
      );

      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.text('Add domain'), findsOneWidget);
      expect(find.byType(TextField), findsNWidgets(2));

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

}
