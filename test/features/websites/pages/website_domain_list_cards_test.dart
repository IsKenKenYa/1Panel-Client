import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/core/services/websites/website_domain_service.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/theme/app_theme.dart';
import 'package:onepanel_client/data/models/website_models.dart';
import 'package:onepanel_client/data/repositories/website_config_repository.dart';
import 'package:onepanel_client/features/websites/pages/website_auth_basic_page.dart';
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

/// 网站条目卡数据替身：提供固定的负载均衡、重定向与基础认证数据。
class _FakeWebsiteConfigRepository extends WebsiteConfigRepository {
  _FakeWebsiteConfigRepository({
    List<Map<String, dynamic>>? loadBalancers,
    List<Map<String, dynamic>>? redirectRules,
    List<Map<String, dynamic>>? authUsers,
    this.failLoad = false,
    this.pendingLoadBalancers,
    this.pendingRedirectRules,
    this.pendingAuthConfig,
  }) : loadBalancers = loadBalancers ?? <Map<String, dynamic>>[],
       redirectRules = redirectRules ?? <Map<String, dynamic>>[],
       authUsers = authUsers ?? <Map<String, dynamic>>[];

  List<Map<String, dynamic>> loadBalancers;
  List<Map<String, dynamic>> redirectRules;
  List<Map<String, dynamic>> authUsers;
  bool failLoad;
  final Completer<List<Map<String, dynamic>>>? pendingLoadBalancers;
  final Completer<List<Map<String, dynamic>>>? pendingRedirectRules;
  final Completer<Map<String, dynamic>>? pendingAuthConfig;
  final List<Map<String, dynamic>> deletedBalancers = <Map<String, dynamic>>[];
  final List<int> deletedRedirectRules = <int>[];
  final List<Map<String, dynamic>> authUpdates = <Map<String, dynamic>>[];

  @override
  Future<List<Map<String, dynamic>>> getWebsiteLoadBalancers(
    int websiteId,
  ) async {
    if (pendingLoadBalancers != null) {
      return pendingLoadBalancers!.future;
    }
    if (failLoad) {
      throw Exception('load balancer load failed');
    }
    return List<Map<String, dynamic>>.of(loadBalancers);
  }

  @override
  Future<void> deleteWebsiteLoadBalancer(Map<String, dynamic> request) async {
    deletedBalancers.add(request);
    loadBalancers = loadBalancers
        .where((item) => item['name'] != request['name'])
        .toList(growable: false);
  }

  @override
  Future<List<Map<String, dynamic>>> getRedirectRules(int websiteId) async {
    if (pendingRedirectRules != null) {
      return pendingRedirectRules!.future;
    }
    if (failLoad) {
      throw Exception('redirect load failed');
    }
    return List<Map<String, dynamic>>.of(redirectRules);
  }

  @override
  Future<void> deleteRedirectRule({
    required int websiteId,
    required int ruleId,
  }) async {
    deletedRedirectRules.add(ruleId);
    redirectRules = redirectRules
        .where((item) => item['id'] != ruleId)
        .toList(growable: false);
  }

  @override
  Future<Map<String, dynamic>> getWebsiteAuthConfig(
    Map<String, dynamic> request,
  ) async {
    if (pendingAuthConfig != null) {
      return pendingAuthConfig!.future;
    }
    if (failLoad) {
      throw Exception('auth load failed');
    }
    return <String, dynamic>{
      'data': List<Map<String, dynamic>>.of(authUsers),
    };
  }

  @override
  Future<void> updateWebsiteAuthConfig(Map<String, dynamic> request) async {
    authUpdates.add(request);
    if (request['operate'] == 'delete') {
      authUsers = authUsers
          .where((item) => item['id'] != request['id'])
          .toList(growable: false);
    }
  }
}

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

const List<Map<String, dynamic>> _redirectEntries = <Map<String, dynamic>>[
  <String, dynamic>{
    'id': 11,
    'source': '/old',
    'target': 'https://example.com/new',
    'type': 301,
  },
  <String, dynamic>{
    'id': 12,
    'source': '/blog',
    'target': 'https://example.com/news',
    'type': 302,
  },
];

const List<WebsiteDomain> _domainEntries = <WebsiteDomain>[
  WebsiteDomain(id: 1, domain: 'example.com', port: 80, ssl: false),
  WebsiteDomain(id: 2, domain: 'api.example.com', port: 443, ssl: true),
];

const List<Map<String, dynamic>> _authUserEntries = <Map<String, dynamic>>[
  <String, dynamic>{'id': 21, 'username': 'alice', 'remark': 'ops'},
  <String, dynamic>{'id': 22, 'username': 'bob', 'remark': 'dev'},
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
          repository: _FakeWebsiteConfigRepository(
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
          repository: _FakeWebsiteConfigRepository(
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
          repository: _FakeWebsiteConfigRepository(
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
      final repository = _FakeWebsiteConfigRepository(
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

      final repository = _FakeWebsiteConfigRepository(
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
          repository: _FakeWebsiteConfigRepository(),
        ),
      );

      expect(find.byType(ModuleEmptyStateWidget), findsOneWidget);
      expect(find.text('No load balancers'), findsOneWidget);
      expect(find.byType(AppCard), findsNothing);
    });

    testWidgets('加载失败使用标准错误态并可重试', (tester) async {
      final repository = _FakeWebsiteConfigRepository(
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
      final repository = _FakeWebsiteConfigRepository(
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
      final repository = _FakeWebsiteConfigRepository(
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
  });

  group('重定向页列表卡', () {
    testWidgets('加载中显示骨架屏', (tester) async {
      final pending = Completer<List<Map<String, dynamic>>>();
      await _pumpPage(
        tester,
        WebsiteRedirectPage(
          websiteId: 1,
          displayName: 'demo',
          repository: _FakeWebsiteConfigRepository(
            pendingRedirectRules: pending,
          ),
        ),
        settle: false,
      );

      expect(find.byType(AppSkeletonList), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byType(AppCard), findsNothing);
    });

    testWidgets('有数据时用 AppCard 渲染源路径、目标地址与行标识菜单', (tester) async {
      await _pumpPage(
        tester,
        WebsiteRedirectPage(
          websiteId: 1,
          displayName: 'demo',
          repository: _FakeWebsiteConfigRepository(
            redirectRules: _redirectEntries,
          ),
        ),
      );

      expect(find.byType(AppCard), findsNWidgets(2));
      expect(find.byType(Card), findsNWidgets(2), reason: '卡片只由 AppCard 提供');
      expect(find.text('/old'), findsOneWidget);
      expect(find.text('-> https://example.com/new (301)'), findsOneWidget);
      expect(find.text('/blog'), findsOneWidget);
      expect(find.text('-> https://example.com/news (302)'), findsOneWidget);
      expect(find.byTooltip('Actions for /old'), findsOneWidget);
      expect(find.byTooltip('Actions for /blog'), findsOneWidget);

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
          repository: _FakeWebsiteConfigRepository(),
        ),
      );

      expect(find.byType(ModuleEmptyStateWidget), findsOneWidget);
      expect(find.text('No redirect rules'), findsOneWidget);
      expect(find.byType(AppCard), findsNothing);
    });

    testWidgets('加载失败使用标准错误态并可重试', (tester) async {
      final repository = _FakeWebsiteConfigRepository(
        redirectRules: _redirectEntries,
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
      final repository = _FakeWebsiteConfigRepository(
        redirectRules: _redirectEntries,
      );
      await _pumpPage(
        tester,
        WebsiteRedirectPage(
          websiteId: 1,
          displayName: 'demo',
          repository: repository,
        ),
      );

      await tester.tap(find.byTooltip('Actions for /old'));
      await tester.pumpAndSettle();
      expect(find.text('Delete'), findsOneWidget);
      expect(find.byType(ListTile), findsNothing);
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();

      expect(find.text('Confirm Deletion'), findsOneWidget);
      expect(find.text('This action cannot be undone.'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pumpAndSettle();

      expect(repository.deletedRedirectRules, <int>[11]);
      expect(find.byType(AppCard), findsOneWidget);
      expect(find.text('/old'), findsNothing);
      expect(find.text('/blog'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('取消确认弹窗不删除规则', (tester) async {
      final repository = _FakeWebsiteConfigRepository(
        redirectRules: _redirectEntries,
      );
      await _pumpPage(
        tester,
        WebsiteRedirectPage(
          websiteId: 1,
          displayName: 'demo',
          repository: repository,
        ),
      );

      await tester.tap(find.byTooltip('Actions for /blog'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(find.text('Confirm Deletion'), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(repository.deletedRedirectRules, isEmpty);
      expect(find.byType(AppCard), findsNWidgets(2));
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
        service: _FakeWebsiteDomainService(domains: _domainEntries),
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
        domains: _domainEntries,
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
      final service = _FakeWebsiteDomainService(domains: _domainEntries);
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
        domains: _domainEntries,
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
      final service = _FakeWebsiteDomainService(domains: _domainEntries);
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
        service: _FakeWebsiteDomainService(domains: _domainEntries),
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

  group('基础认证页列表卡', () {
    testWidgets('加载中显示骨架屏', (tester) async {
      final pending = Completer<Map<String, dynamic>>();
      await _pumpPage(
        tester,
        WebsiteAuthBasicPage(
          websiteId: 1,
          displayName: 'demo',
          repository: _FakeWebsiteConfigRepository(
            pendingAuthConfig: pending,
          ),
        ),
        settle: false,
      );

      expect(find.byType(AppSkeletonList), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byType(AppCard), findsNothing);
    });

    testWidgets('有数据时用 AppCard 渲染用户名、备注与行标识菜单', (tester) async {
      await _pumpPage(
        tester,
        WebsiteAuthBasicPage(
          websiteId: 1,
          displayName: 'demo',
          repository: _FakeWebsiteConfigRepository(
            authUsers: _authUserEntries,
          ),
        ),
      );

      expect(find.byType(AppCard), findsNWidgets(2));
      expect(find.byType(Card), findsNWidgets(2), reason: '卡片只由 AppCard 提供');
      expect(find.text('demo - Auth'), findsOneWidget);
      expect(find.text('alice'), findsOneWidget);
      expect(find.text('ops'), findsOneWidget);
      expect(find.text('bob'), findsOneWidget);
      expect(find.text('dev'), findsOneWidget);
      expect(find.byTooltip('Actions for alice'), findsOneWidget);
      expect(find.byTooltip('Actions for bob'), findsOneWidget);

      final badges = tester
          .widgetList<SectionEntryIconBadge>(
            find.byType(SectionEntryIconBadge),
          )
          .toList(growable: false);
      expect(
        badges.map((badge) => badge.icon).toList(),
        <IconData>[Icons.person_outline, Icons.person_outline],
      );
      expect(
        badges.map((badge) => badge.color).toList(),
        <Color>[AppDesignTokens.accentPurple, AppDesignTokens.accentPurple],
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('空列表使用标准空态组件', (tester) async {
      await _pumpPage(
        tester,
        WebsiteAuthBasicPage(
          websiteId: 1,
          displayName: 'demo',
          repository: _FakeWebsiteConfigRepository(),
        ),
      );

      expect(find.byType(ModuleEmptyStateWidget), findsOneWidget);
      expect(find.text('No auth users'), findsOneWidget);
      expect(find.byType(AppCard), findsNothing);
    });

    testWidgets('加载失败使用标准错误态并可重试', (tester) async {
      final repository = _FakeWebsiteConfigRepository(
        authUsers: _authUserEntries,
        failLoad: true,
      );
      await _pumpPage(
        tester,
        WebsiteAuthBasicPage(
          websiteId: 1,
          displayName: 'demo',
          repository: repository,
        ),
      );

      expect(find.byType(ModuleErrorStateWidget), findsOneWidget);
      expect(find.text('Failed to load'), findsOneWidget);
      expect(find.textContaining('auth load failed'), findsOneWidget);

      repository.failLoad = false;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();

      expect(find.byType(ModuleErrorStateWidget), findsNothing);
      expect(find.byType(AppCard), findsNWidgets(2));
      expect(tester.takeException(), isNull);
    });

    testWidgets('行标识菜单经确认后删除并刷新列表', (tester) async {
      final repository = _FakeWebsiteConfigRepository(
        authUsers: _authUserEntries,
      );
      await _pumpPage(
        tester,
        WebsiteAuthBasicPage(
          websiteId: 1,
          displayName: 'demo',
          repository: repository,
        ),
      );

      await tester.tap(find.byTooltip('Actions for alice'));
      await tester.pumpAndSettle();
      expect(find.text('Delete'), findsOneWidget);
      expect(find.byType(ListTile), findsNothing);

      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(find.text('Confirm Deletion'), findsOneWidget);
      expect(find.text('This action cannot be undone.'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pumpAndSettle();

      expect(repository.authUpdates, <Map<String, dynamic>>[
        <String, dynamic>{'websiteId': 1, 'id': 21, 'operate': 'delete'},
      ]);
      expect(find.byType(AppCard), findsOneWidget);
      expect(find.text('alice'), findsNothing);
      expect(find.text('bob'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('基础认证删除取消时不发送请求', (tester) async {
      final repository = _FakeWebsiteConfigRepository(
        authUsers: _authUserEntries,
      );
      await _pumpPage(
        tester,
        WebsiteAuthBasicPage(
          websiteId: 1,
          displayName: 'demo',
          repository: repository,
        ),
      );

      await tester.tap(find.byTooltip('Actions for alice'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(find.text('Confirm Deletion'), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(repository.authUpdates, isEmpty);
      expect(find.byType(AppCard), findsNWidgets(2));
      expect(find.text('alice'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
