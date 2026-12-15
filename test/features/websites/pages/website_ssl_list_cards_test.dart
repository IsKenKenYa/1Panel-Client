import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:onepanel_client/core/services/website/website_certificate_service.dart';
import 'package:onepanel_client/core/theme/app_theme.dart';
import 'package:onepanel_client/data/models/common_models.dart';
import 'package:onepanel_client/data/models/ssl_models.dart';
import 'package:onepanel_client/data/models/website_template_models.dart';
import 'package:onepanel_client/data/repositories/website_repository.dart';
import 'package:onepanel_client/data/repositories/website_ssl_repository.dart';
import 'package:onepanel_client/features/websites/pages/website_ssl_accounts_page.dart';
import 'package:onepanel_client/features/websites/pages/website_ssl_center_page.dart';
import 'package:onepanel_client/features/websites/pages/website_template_outputs_page.dart';
import 'package:onepanel_client/features/websites/pages/website_templates_page.dart';
import 'package:onepanel_client/features/websites/providers/website_ssl_accounts_provider.dart';
import 'package:onepanel_client/features/websites/providers/website_ssl_center_provider.dart';
import 'package:onepanel_client/features/websites/providers/website_template_provider.dart';
import 'package:onepanel_client/l10n/generated/app_localizations.dart';
import 'package:onepanel_client/shared/shell/controllers/current_server_controller.dart';
import 'package:onepanel_client/shared/widgets/app_card.dart';
import 'package:onepanel_client/shared/widgets/app_skeleton.dart';
import 'package:onepanel_client/shared/widgets/operations/module_empty_state_widget.dart';
import 'package:onepanel_client/shared/widgets/operations/module_error_state_widget.dart';
import 'package:onepanel_client/shared/widgets/section_card.dart';

class _FakeCurrentServerController extends CurrentServerController {
  _FakeCurrentServerController(this._currentServerId);

  final String _currentServerId;

  @override
  String? get currentServerId => _currentServerId;

  @override
  bool get hasServer => true;
}

class _FakeSslAccountsRepository extends WebsiteSslRepository {
  _FakeSslAccountsRepository({
    List<Map<String, dynamic>> certificateAuthorities =
        const <Map<String, dynamic>>[],
    List<Map<String, dynamic>> acmeAccounts =
        const <Map<String, dynamic>>[],
    List<Map<String, dynamic>> dnsAccounts =
        const <Map<String, dynamic>>[],
    this.error,
  })  : _certificateAuthorities =
            List<Map<String, dynamic>>.of(certificateAuthorities),
        _acmeAccounts = List<Map<String, dynamic>>.of(acmeAccounts),
        _dnsAccounts = List<Map<String, dynamic>>.of(dnsAccounts);

  final List<Map<String, dynamic>> _certificateAuthorities;
  final List<Map<String, dynamic>> _acmeAccounts;
  final List<Map<String, dynamic>> _dnsAccounts;
  final Object? error;
  int deleteDnsCallCount = 0;

  @override
  Future<List<Map<String, dynamic>>> loadCertificateAuthorities({
    bool forceRefresh = false,
  }) async {
    if (error != null) {
      throw error!;
    }
    return List<Map<String, dynamic>>.of(_certificateAuthorities);
  }

  @override
  Future<List<Map<String, dynamic>>> loadAcmeAccounts({
    bool forceRefresh = false,
  }) async {
    if (error != null) {
      throw error!;
    }
    return List<Map<String, dynamic>>.of(_acmeAccounts);
  }

  @override
  Future<List<Map<String, dynamic>>> loadDnsAccounts({
    bool forceRefresh = false,
  }) async {
    if (error != null) {
      throw error!;
    }
    return List<Map<String, dynamic>>.of(_dnsAccounts);
  }

  @override
  Future<void> deleteDnsAccount(int id) async {
    deleteDnsCallCount += 1;
    _dnsAccounts.removeWhere((item) => item['id'] == id);
  }
}

class _FakeWebsiteCertificateService extends WebsiteCertificateService {
  _FakeWebsiteCertificateService({
    List<WebsiteSSL> certificates = const <WebsiteSSL>[],
    this.error,
  }) : _certificates = List<WebsiteSSL>.of(certificates);

  final List<WebsiteSSL> _certificates;
  final Object? error;

  @override
  Future<List<WebsiteSSL>> listCertificates({
    String order = 'descending',
    String orderBy = 'expire_date',
    String? domain,
    String? acmeAccountId,
  }) async {
    if (error != null) {
      throw error!;
    }
    return List<WebsiteSSL>.of(_certificates);
  }
}

class _FakeWebsiteTemplateRepository extends WebsiteRepository {
  _FakeWebsiteTemplateRepository({
    List<WebsiteTemplateDto> templates = const <WebsiteTemplateDto>[],
    List<WebsiteTemplateOutputDto> outputs =
        const <WebsiteTemplateOutputDto>[],
    this.error,
  })  : _templates = List<WebsiteTemplateDto>.of(templates),
        _outputs = List<WebsiteTemplateOutputDto>.of(outputs);

  final List<WebsiteTemplateDto> _templates;
  final List<WebsiteTemplateOutputDto> _outputs;
  final Object? error;
  final List<int> deletedTemplateIds = <int>[];
  final List<int> deletedOutputIds = <int>[];
  final List<int?> requestedTemplateIds = <int?>[];

  @override
  Future<PageResult<WebsiteTemplateDto>> searchTemplates({
    String? name,
    String? type,
    int page = 1,
    int pageSize = 20,
  }) async {
    if (error != null) {
      throw error!;
    }
    return PageResult<WebsiteTemplateDto>(
      items: List<WebsiteTemplateDto>.of(_templates),
      total: _templates.length,
    );
  }

  @override
  Future<PageResult<WebsiteTemplateOutputDto>> searchOutputs({
    int? templateID,
    int page = 1,
    int pageSize = 20,
  }) async {
    requestedTemplateIds.add(templateID);
    if (error != null) {
      throw error!;
    }
    return PageResult<WebsiteTemplateOutputDto>(
      items: List<WebsiteTemplateOutputDto>.of(_outputs),
      total: _outputs.length,
    );
  }

  @override
  Future<void> deleteTemplate(int id) async {
    deletedTemplateIds.add(id);
    _templates.removeWhere((item) => item.id == id);
  }

  @override
  Future<void> deleteOutput(int id) async {
    deletedOutputIds.add(id);
    _outputs.removeWhere((item) => item.id == id);
  }
}

class _PendingWebsiteTemplateRepository extends WebsiteRepository {
  final Completer<PageResult<WebsiteTemplateDto>> templates =
      Completer<PageResult<WebsiteTemplateDto>>();
  final Completer<PageResult<WebsiteTemplateOutputDto>> outputs =
      Completer<PageResult<WebsiteTemplateOutputDto>>();

  @override
  Future<PageResult<WebsiteTemplateDto>> searchTemplates({
    String? name,
    String? type,
    int page = 1,
    int pageSize = 20,
  }) {
    return templates.future;
  }

  @override
  Future<PageResult<WebsiteTemplateOutputDto>> searchOutputs({
    int? templateID,
    int page = 1,
    int pageSize = 20,
  }) {
    return outputs.future;
  }
}

const List<WebsiteTemplateDto> _templateItems = <WebsiteTemplateDto>[
  WebsiteTemplateDto(
    id: 3,
    name: 'nginx-basic',
    type: 'single',
    content: 'server {}',
    filePath: '/templates/nginx.zip',
    remark: 'demo',
    variables: '[]',
    createdAt: '2026-11-12 10:00:00',
    updatedAt: '2026-11-12 11:00:00',
  ),
];

const List<WebsiteTemplateOutputDto> _outputItems =
    <WebsiteTemplateOutputDto>[
  WebsiteTemplateOutputDto(
    id: 8,
    name: 'prod-conf',
    templateID: 3,
    templateName: 'nginx-basic',
    templateType: 'single',
    outputPath: '/etc/nginx/prod.conf',
    variableValues: '{}',
    createdAt: '2026-11-12 10:00:00',
    updatedAt: '2026-11-12 11:00:00',
  ),
];

List<Map<String, dynamic>> _caAccounts() {
  return <Map<String, dynamic>>[
    <String, dynamic>{
      'id': 3,
      'name': 'internal-ca',
      'commonName': 'Internal Root CA',
      'organization': 'Acme',
      'sslID': 99,
    },
  ];
}

List<Map<String, dynamic>> _acmeAccounts() {
  return <Map<String, dynamic>>[
    <String, dynamic>{
      'id': 2,
      'email': 'ops@example.com',
      'type': 'letsencrypt',
      'useProxy': false,
    },
  ];
}

List<Map<String, dynamic>> _dnsAccounts() {
  return <Map<String, dynamic>>[
    <String, dynamic>{
      'id': 1,
      'name': 'dns-main',
      'type': 'cloudflare',
      'authorization': <String, dynamic>{'token': 'x'},
    },
  ];
}

List<WebsiteSSL> _centerCertificates() {
  final now = DateTime.now();
  return <WebsiteSSL>[
    WebsiteSSL(
      id: 1,
      primaryDomain: 'expired.example.com',
      provider: 'letsencrypt',
      expireDate: now.subtract(const Duration(days: 5)).toIso8601String(),
      websites: const <Website>[
        Website(id: 11, primaryDomain: 'site.example.com'),
      ],
    ),
    WebsiteSSL(
      id: 2,
      primaryDomain: 'soon.example.com',
      provider: 'letsencrypt',
      expireDate: now.add(const Duration(days: 3)).toIso8601String(),
    ),
    WebsiteSSL(
      id: 3,
      primaryDomain: 'healthy.example.com',
      provider: 'custom',
      expireDate: now.add(const Duration(days: 40)).toIso8601String(),
    ),
  ];
}

Widget _wrapPage(Widget home, {Locale locale = const Locale('en')}) {
  return MaterialApp(
    theme: AppTheme.getLightTheme(),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    locale: locale,
    home: home,
  );
}

Widget _wrapTemplatePage(
  WebsiteTemplateProvider provider,
  Widget home,
) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<CurrentServerController>.value(
        value: _FakeCurrentServerController('server-1'),
      ),
      ChangeNotifierProvider<WebsiteTemplateProvider>.value(value: provider),
    ],
    child: _wrapPage(home),
  );
}

void _usePhoneViewport(WidgetTester tester, {double height = 844}) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(390, height);
  addTearDown(tester.view.reset);
}

void main() {
  group('SSL 账户页列表卡', () {
    testWidgets('空列表三个页签均使用标准空态组件', (tester) async {
      final provider = WebsiteSslAccountsProvider(
        repository: _FakeSslAccountsRepository(),
      );

      await tester.pumpWidget(
        _wrapPage(WebsiteSslAccountsPage(provider: provider)),
      );
      await tester.pumpAndSettle();

      expect(find.byType(AppCard), findsNothing);
      expect(find.byType(ModuleEmptyStateWidget), findsOneWidget);
      expect(find.text('No accounts'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);

      await tester.tap(find.text('ACME'));
      await tester.pumpAndSettle();
      expect(find.byType(ModuleEmptyStateWidget), findsOneWidget);
      expect(find.text('No accounts'), findsOneWidget);

      await tester.tap(find.text('DNS'));
      await tester.pumpAndSettle();
      expect(find.byType(ModuleEmptyStateWidget), findsOneWidget);
      expect(find.text('No accounts'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('加载失败使用标准错误态组件', (tester) async {
      final provider = WebsiteSslAccountsProvider(
        repository: _FakeSslAccountsRepository(
          error: Exception('accounts-load-failed'),
        ),
      );

      await tester.pumpWidget(
        _wrapPage(WebsiteSslAccountsPage(provider: provider)),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ModuleErrorStateWidget), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
      expect(find.byType(AppCard), findsNothing);
      expect(find.byType(ModuleEmptyStateWidget), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('CA 条目使用 AppCard 并保留获取、续签、下载、删除按钮',
        (tester) async {
      _usePhoneViewport(tester);
      final provider = WebsiteSslAccountsProvider(
        repository: _FakeSslAccountsRepository(
          certificateAuthorities: _caAccounts(),
        ),
      );

      await tester.pumpWidget(
        _wrapPage(WebsiteSslAccountsPage(provider: provider)),
      );
      await tester.pumpAndSettle();

      expect(find.byType(AppCard), findsOneWidget);
      expect(find.byType(Card), findsOneWidget, reason: '卡片只由 AppCard 提供');
      final badge = tester.widget<SectionEntryIconBadge>(
        find.byType(SectionEntryIconBadge),
      );
      expect(badge.icon, Icons.workspace_premium_outlined);
      expect(find.text('internal-ca'), findsOneWidget);
      expect(find.text('Internal Root CA'), findsOneWidget);
      expect(find.byTooltip('Obtain certificate'), findsOneWidget);
      expect(find.byTooltip('Renew certificate'), findsOneWidget);
      expect(find.byTooltip('Download CA file'), findsOneWidget);
      expect(find.byTooltip('Delete'), findsOneWidget);
      final buttons = tester.widgetList<IconButton>(
        find.descendant(
          of: find.byType(AppCard),
          matching: find.byType(IconButton),
        ),
      );
      expect(buttons, hasLength(4));
      expect(buttons.every((button) => button.onPressed != null), isTrue);
      final rowCenters = <String>[
        'Obtain certificate',
        'Renew certificate',
        'Download CA file',
        'Delete',
      ].map((tooltip) => tester.getCenter(find.byTooltip(tooltip)).dy).toSet();
      expect(
        rowCenters,
        hasLength(1),
        reason: '390dp 视口下四个操作按钮位于同一行',
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('CA 条目缺少账户 ID 时操作按钮禁用', (tester) async {
      _usePhoneViewport(tester);
      final provider = WebsiteSslAccountsProvider(
        repository: _FakeSslAccountsRepository(
          certificateAuthorities: <Map<String, dynamic>>[
            <String, dynamic>{
              'name': 'missing-id-ca',
              'commonName': 'Missing ID CA',
            },
          ],
        ),
      );

      await tester.pumpWidget(
        _wrapPage(WebsiteSslAccountsPage(provider: provider)),
      );
      await tester.pumpAndSettle();

      expect(find.byType(AppCard), findsOneWidget);
      expect(find.text('missing-id-ca'), findsOneWidget);
      final buttons = tester.widgetList<IconButton>(
        find.descendant(
          of: find.byType(AppCard),
          matching: find.byType(IconButton),
        ),
      );
      expect(buttons, hasLength(4));
      expect(buttons.every((button) => button.onPressed == null), isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets('ACME 条目使用 AppCard 并保留编辑入口', (tester) async {
      _usePhoneViewport(tester);
      final provider = WebsiteSslAccountsProvider(
        repository: _FakeSslAccountsRepository(
          acmeAccounts: _acmeAccounts(),
        ),
      );

      await tester.pumpWidget(
        _wrapPage(WebsiteSslAccountsPage(provider: provider)),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('ACME'));
      await tester.pumpAndSettle();

      expect(find.byType(AppCard), findsOneWidget);
      final badge = tester.widget<SectionEntryIconBadge>(
        find.byType(SectionEntryIconBadge),
      );
      expect(badge.icon, Icons.email_outlined);
      expect(find.text('ops@example.com'), findsOneWidget);
      expect(find.text('letsencrypt · No'), findsOneWidget);
      expect(find.byTooltip('Edit'), findsOneWidget);
      expect(find.byTooltip('Delete'), findsOneWidget);

      await tester.tap(find.byTooltip('Edit'));
      await tester.pumpAndSettle();
      expect(find.text('Edit ACME account'), findsOneWidget);
      final emailField = tester.widget<TextField>(find.byType(TextField));
      expect(emailField.controller?.text, 'ops@example.com');
      expect(emailField.enabled, isFalse);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Edit ACME account'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('DNS 条目使用 AppCard 并保留删除确认', (tester) async {
      _usePhoneViewport(tester);
      final repository = _FakeSslAccountsRepository(
        dnsAccounts: _dnsAccounts(),
      );
      final provider = WebsiteSslAccountsProvider(repository: repository);

      await tester.pumpWidget(
        _wrapPage(WebsiteSslAccountsPage(provider: provider)),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('DNS'));
      await tester.pumpAndSettle();

      expect(find.byType(AppCard), findsOneWidget);
      final badge = tester.widget<SectionEntryIconBadge>(
        find.byType(SectionEntryIconBadge),
      );
      expect(badge.icon, Icons.dns_outlined);
      expect(find.text('dns-main'), findsOneWidget);
      expect(find.text('cloudflare · 1'), findsOneWidget);
      expect(find.byTooltip('Edit'), findsOneWidget);
      expect(find.byTooltip('Delete'), findsOneWidget);

      await tester.tap(find.byTooltip('Delete'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(FilledButton, 'Delete'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pumpAndSettle();

      expect(repository.deleteDnsCallCount, 1);
      expect(find.byType(AppCard), findsNothing);
      expect(find.byType(ModuleEmptyStateWidget), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('SSL 中心页列表卡', () {
    testWidgets('空证书列表使用标准空态组件', (tester) async {
      final provider = WebsiteSslCenterProvider(
        service: _FakeWebsiteCertificateService(),
      );

      await tester.pumpWidget(
        _wrapPage(WebsiteSslCenterPage(provider: provider)),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ModuleEmptyStateWidget), findsOneWidget);
      expect(find.text('No certificates'), findsOneWidget);
      expect(find.byType(AppCard), findsNothing);
      expect(find.text('Expiration view'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('加载失败使用标准错误态组件', (tester) async {
      final provider = WebsiteSslCenterProvider(
        service: _FakeWebsiteCertificateService(
          error: Exception('ssl-center-load-failed'),
        ),
      );

      await tester.pumpWidget(
        _wrapPage(WebsiteSslCenterPage(provider: provider)),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ModuleErrorStateWidget), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
      expect(find.byType(AppCard), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('证书条目使用 AppCard 与行标识操作菜单并支持到期窗口切换',
        (tester) async {
      _usePhoneViewport(tester, height: 1200);
      final provider = WebsiteSslCenterProvider(
        service: _FakeWebsiteCertificateService(
          certificates: _centerCertificates(),
        ),
      );

      await tester.pumpWidget(
        _wrapPage(WebsiteSslCenterPage(provider: provider)),
      );
      await tester.pumpAndSettle();

      expect(find.byType(AppCard), findsNWidgets(3));
      expect(find.byType(SectionEntryIconBadge), findsNWidgets(3));
      expect(find.byTooltip('Actions for expired.example.com'), findsOneWidget);
      expect(find.byTooltip('Actions for soon.example.com'), findsOneWidget);
      expect(find.byTooltip('Actions for healthy.example.com'), findsOneWidget);
      expect(find.textContaining('Affected websites: 1'), findsOneWidget);
      expect(
        find.textContaining('Open bound site: expired.example.com (1)'),
        findsOneWidget,
      );
      expect(find.text('All (3)'), findsOneWidget);
      expect(find.text('Within 7 days'), findsOneWidget);

      await tester.tap(find.text('Expired (1)'));
      await tester.pumpAndSettle();

      expect(find.byType(AppCard), findsOneWidget);
      expect(find.byTooltip('Actions for expired.example.com'), findsOneWidget);
      expect(find.byTooltip('Actions for healthy.example.com'), findsNothing);
      expect(find.text('healthy.example.com'), findsNothing);
      expect(find.text('Within 7 days'), findsNothing);

      await tester.tap(find.byTooltip('Actions for expired.example.com'));
      await tester.pumpAndSettle();
      expect(find.text('Certificate'), findsOneWidget);
      expect(find.text('Request certificate'), findsOneWidget);
      expect(find.text('Update certificate'), findsOneWidget);
      expect(find.text('Delete'), findsOneWidget);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      expect(find.text('Request certificate'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  group('网站模板页列表卡', () {
    testWidgets('首屏加载展示标准骨架屏', (tester) async {
      final repository = _PendingWebsiteTemplateRepository();
      final provider = WebsiteTemplateProvider(repository: repository);

      await tester.pumpWidget(
        _wrapTemplatePage(provider, const WebsiteTemplatesPage()),
      );
      await tester.pump();

      expect(find.byType(AppSkeletonList), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byType(AppCard), findsNothing);

      repository.templates.complete(
        const PageResult<WebsiteTemplateDto>(
          items: _templateItems,
          total: 1,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(AppCard), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('空列表使用标准空态组件', (tester) async {
      final provider = WebsiteTemplateProvider(
        repository: _FakeWebsiteTemplateRepository(),
      );

      await tester.pumpWidget(
        _wrapTemplatePage(provider, const WebsiteTemplatesPage()),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ModuleEmptyStateWidget), findsOneWidget);
      expect(find.text('No website templates'), findsOneWidget);
      expect(find.byType(AppCard), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('加载失败使用标准错误态组件', (tester) async {
      final provider = WebsiteTemplateProvider(
        repository: _FakeWebsiteTemplateRepository(
          error: Exception('template-load-failed'),
        ),
      );

      await tester.pumpWidget(
        _wrapTemplatePage(provider, const WebsiteTemplatesPage()),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ModuleErrorStateWidget), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
      expect(find.byType(AppCard), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('模板条目使用 AppCard 与行标识操作菜单并保留删除确认',
        (tester) async {
      _usePhoneViewport(tester);
      final repository = _FakeWebsiteTemplateRepository(
        templates: _templateItems,
      );
      final provider = WebsiteTemplateProvider(repository: repository);

      await tester.pumpWidget(
        _wrapTemplatePage(provider, const WebsiteTemplatesPage()),
      );
      await tester.pumpAndSettle();

      expect(find.byType(AppCard), findsOneWidget);
      expect(find.byType(Card), findsOneWidget, reason: '卡片只由 AppCard 提供');
      final badge = tester.widget<SectionEntryIconBadge>(
        find.byType(SectionEntryIconBadge),
      );
      expect(badge.icon, Icons.description_outlined);
      expect(find.text('nginx-basic'), findsOneWidget);
      expect(find.text('single · demo'), findsOneWidget);
      expect(find.byTooltip('Actions for nginx-basic'), findsOneWidget);

      await tester.tap(find.byTooltip('Actions for nginx-basic'));
      await tester.pumpAndSettle();
      expect(find.text('Generate Output'), findsOneWidget);
      expect(find.text('Edit Template'), findsOneWidget);
      expect(find.text('Delete'), findsOneWidget);

      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(find.text('Delete this template?'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'Confirm'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Confirm'));
      await tester.pumpAndSettle();

      expect(repository.deletedTemplateIds, <int>[3]);
      expect(find.byType(AppCard), findsNothing);
      expect(find.byType(ModuleEmptyStateWidget), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('模板输出页列表卡', () {
    testWidgets('首屏加载展示标准骨架屏', (tester) async {
      final repository = _PendingWebsiteTemplateRepository();
      final provider = WebsiteTemplateProvider(repository: repository);

      await tester.pumpWidget(
        _wrapTemplatePage(provider, const WebsiteTemplateOutputsPage()),
      );
      await tester.pump();

      expect(find.byType(AppSkeletonList), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byType(AppCard), findsNothing);

      repository.outputs.complete(
        const PageResult<WebsiteTemplateOutputDto>(
          items: _outputItems,
          total: 1,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(AppCard), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('空列表使用标准空态组件', (tester) async {
      final provider = WebsiteTemplateProvider(
        repository: _FakeWebsiteTemplateRepository(),
      );

      await tester.pumpWidget(
        _wrapTemplatePage(provider, const WebsiteTemplateOutputsPage()),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ModuleEmptyStateWidget), findsOneWidget);
      expect(find.text('No template outputs'), findsOneWidget);
      expect(find.byType(AppCard), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('加载失败使用标准错误态组件', (tester) async {
      final provider = WebsiteTemplateProvider(
        repository: _FakeWebsiteTemplateRepository(
          error: Exception('output-load-failed'),
        ),
      );

      await tester.pumpWidget(
        _wrapTemplatePage(provider, const WebsiteTemplateOutputsPage()),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ModuleErrorStateWidget), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
      expect(find.byType(AppCard), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('输出条目使用 AppCard 与行标识操作菜单并保留删除确认',
        (tester) async {
      _usePhoneViewport(tester);
      final repository = _FakeWebsiteTemplateRepository(
        outputs: _outputItems,
      );
      final provider = WebsiteTemplateProvider(repository: repository);

      await tester.pumpWidget(
        _wrapTemplatePage(provider, const WebsiteTemplateOutputsPage()),
      );
      await tester.pumpAndSettle();

      expect(find.byType(AppCard), findsOneWidget);
      expect(find.byType(Card), findsOneWidget, reason: '卡片只由 AppCard 提供');
      final badge = tester.widget<SectionEntryIconBadge>(
        find.byType(SectionEntryIconBadge),
      );
      expect(badge.icon, Icons.output_outlined);
      expect(find.text('prod-conf'), findsOneWidget);
      expect(find.text('nginx-basic · /etc/nginx/prod.conf'), findsOneWidget);
      expect(find.byTooltip('Actions for prod-conf'), findsOneWidget);

      await tester.tap(find.byTooltip('Actions for prod-conf'));
      await tester.pumpAndSettle();
      expect(find.text('Delete'), findsOneWidget);

      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(find.text('Delete this output?'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'Confirm'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Confirm'));
      await tester.pumpAndSettle();

      expect(repository.deletedOutputIds, <int>[8]);
      expect(find.byType(AppCard), findsNothing);
      expect(find.byType(ModuleEmptyStateWidget), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
