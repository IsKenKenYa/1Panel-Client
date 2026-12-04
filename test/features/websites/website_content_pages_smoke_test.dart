import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/features/shell/controllers/current_server_controller.dart';
import 'package:onepanel_client/features/websites/pages/website_auth_basic_page.dart';
import 'package:onepanel_client/features/websites/pages/website_basic_config_page.dart';
import 'package:onepanel_client/features/websites/pages/website_certificate_detail_page.dart';
import 'package:onepanel_client/features/websites/pages/website_detail_page.dart';
import 'package:onepanel_client/features/websites/pages/website_domain_page.dart';
import 'package:onepanel_client/features/websites/pages/website_https_page.dart';
import 'package:onepanel_client/features/websites/pages/website_load_balancer_page.dart';
import 'package:onepanel_client/features/websites/pages/website_log_page.dart';
import 'package:onepanel_client/features/websites/pages/website_redirect_page.dart';
import 'package:onepanel_client/features/websites/pages/website_resource_page.dart';
import 'package:onepanel_client/features/websites/pages/website_routing_rules_page.dart';
import 'package:onepanel_client/features/websites/pages/website_security_access_page.dart';
import 'package:onepanel_client/features/websites/pages/website_site_ssl_page.dart';
import 'package:onepanel_client/features/websites/website_ssl_page.dart';
import 'package:onepanel_client/l10n/generated/app_localizations.dart';
import 'package:provider/provider.dart';

Widget _wrap(Widget child) {
  return MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    locale: const Locale('en'),
    home: ChangeNotifierProvider<CurrentServerController>(
      create: (_) => CurrentServerController(),
      child: child,
    ),
  );
}

void main() {
  testWidgets('网站基础认证页呈现页面骨架', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const WebsiteAuthBasicPage(websiteId: 1, displayName: 'demo'),
      ),
    );
    await tester.pump();

    expect(find.byType(WebsiteAuthBasicPage), findsOneWidget);
  });

  testWidgets('网站基础配置页呈现页面骨架', (tester) async {
    await tester.pumpWidget(_wrap(const WebsiteBasicConfigPage(websiteId: 1)));
    await tester.pump();

    expect(find.byType(WebsiteBasicConfigPage), findsOneWidget);
  });

  testWidgets('证书详情页呈现页面骨架', (tester) async {
    await tester.pumpWidget(
      _wrap(const WebsiteCertificateDetailPage(certificateId: 1)),
    );
    await tester.pump();

    expect(find.byType(WebsiteCertificateDetailPage), findsOneWidget);
  });

  testWidgets('网站详情页呈现页面骨架', (tester) async {
    await tester.pumpWidget(_wrap(const WebsiteDetailPage(websiteId: 1)));
    await tester.pump();

    expect(find.byType(WebsiteDetailPage), findsOneWidget);
  });

  testWidgets('网站域名页呈现页面骨架', (tester) async {
    await tester.pumpWidget(_wrap(const WebsiteDomainPage(websiteId: 1)));
    await tester.pump();

    expect(find.byType(WebsiteDomainPage), findsOneWidget);
  });

  testWidgets('网站 HTTPS 页呈现页面骨架', (tester) async {
    await tester.pumpWidget(
      _wrap(const WebsiteHttpsPage(websiteId: 1, displayName: 'demo')),
    );
    await tester.pump();

    expect(find.byType(WebsiteHttpsPage), findsOneWidget);
  });

  testWidgets('网站负载均衡页呈现页面骨架', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const WebsiteLoadBalancerPage(websiteId: 1, displayName: 'demo'),
      ),
    );
    await tester.pump();

    expect(find.byType(WebsiteLoadBalancerPage), findsOneWidget);
  });

  testWidgets('网站日志页呈现页面骨架', (tester) async {
    await tester.pumpWidget(
      _wrap(const WebsiteLogPage(websiteId: 1, displayName: 'demo')),
    );
    await tester.pump();

    expect(find.byType(WebsiteLogPage), findsOneWidget);
  });

  testWidgets('网站重定向页呈现页面骨架', (tester) async {
    await tester.pumpWidget(
      _wrap(const WebsiteRedirectPage(websiteId: 1, displayName: 'demo')),
    );
    await tester.pump();

    expect(find.byType(WebsiteRedirectPage), findsOneWidget);
  });

  testWidgets('网站资源页呈现页面骨架', (tester) async {
    await tester.pumpWidget(
      _wrap(const WebsiteResourcePage(websiteId: 1, displayName: 'demo')),
    );
    await tester.pump();

    expect(find.byType(WebsiteResourcePage), findsOneWidget);
  });

  testWidgets('网站路由规则页呈现页面骨架', (tester) async {
    await tester.pumpWidget(
      _wrap(const WebsiteRoutingRulesPage(websiteId: 1)),
    );
    await tester.pump();

    expect(find.byType(WebsiteRoutingRulesPage), findsOneWidget);
  });

  testWidgets('网站安全访问页呈现页面骨架', (tester) async {
    await tester.pumpWidget(_wrap(const WebsiteSecurityAccessPage(websiteId: 1)));
    await tester.pump();

    expect(find.byType(WebsiteSecurityAccessPage), findsOneWidget);
  });

  testWidgets('网站站点证书页呈现页面骨架', (tester) async {
    await tester.pumpWidget(_wrap(const WebsiteSiteSslPage(websiteId: 1)));
    await tester.pump();

    expect(find.byType(WebsiteSiteSslPage), findsOneWidget);
  });

  testWidgets('网站证书主页呈现页面骨架', (tester) async {
    await tester.pumpWidget(_wrap(const WebsiteSslPage(websiteId: 1)));
    await tester.pump();

    expect(find.byType(WebsiteSslPage), findsOneWidget);
  });
}
