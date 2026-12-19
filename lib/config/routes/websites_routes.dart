// 网站管理、网站子页与 OpenResty 相关路由。
import 'package:flutter/material.dart';
import 'package:onepanel_client/config/app_route_constants.dart';
import 'package:onepanel_client/config/app_router_pages.dart';
import 'package:onepanel_client/config/routes/route_entry_helpers.dart';
import 'package:onepanel_client/features/openresty/openresty_page.dart';
import 'package:onepanel_client/features/openresty/pages/openresty_source_editor_page.dart';
import 'package:onepanel_client/features/openresty/providers/openresty_provider.dart';
import 'package:onepanel_client/features/websites/pages/website_auth_basic_page.dart';
import 'package:onepanel_client/features/websites/pages/website_certificate_detail_page.dart';
import 'package:onepanel_client/features/websites/pages/website_config_center_page.dart';
import 'package:onepanel_client/features/websites/pages/website_create_flow_page.dart';
import 'package:onepanel_client/features/websites/pages/website_dns_records_page.dart';
import 'package:onepanel_client/features/websites/pages/website_https_page.dart';
import 'package:onepanel_client/features/websites/pages/website_load_balancer_page.dart';
import 'package:onepanel_client/features/websites/pages/website_log_page.dart';
import 'package:onepanel_client/features/websites/pages/website_redirect_page.dart';
import 'package:onepanel_client/features/websites/pages/website_resource_page.dart';
import 'package:onepanel_client/features/websites/pages/website_routing_rules_page.dart';
import 'package:onepanel_client/features/websites/pages/website_security_access_page.dart';
import 'package:onepanel_client/features/websites/pages/website_site_ssl_page.dart';
import 'package:onepanel_client/features/websites/pages/website_ssl_center_page.dart';
import 'package:onepanel_client/features/websites/pages/website_template_form_page.dart';
import 'package:onepanel_client/features/websites/pages/website_template_output_create_page.dart';
import 'package:onepanel_client/features/websites/pages/website_template_outputs_page.dart';
import 'package:onepanel_client/features/websites/pages/website_templates_page.dart';
import 'package:onepanel_client/features/websites/pages/website_toggle_config_page.dart';
import 'package:onepanel_client/features/websites/providers/website_template_provider.dart';
import 'package:onepanel_client/features/websites/website_detail_page.dart';
import 'package:onepanel_client/features/websites/website_domain_page.dart';
import 'package:onepanel_client/features/websites/websites_page.dart';
import 'package:onepanel_client/ui/routing/route_registry.dart';
import 'package:provider/provider.dart';

Map<String, RouteEntry> buildWebsitesRouteEntries() {
  return <String, RouteEntry>{
    AppRoutes.websites: shellAwareModuleEntry(
      routeName: AppRoutes.websites,
      defaultBuilder: (_, _) => const WebsitesPage(),
    ),
    AppRoutes.websiteCreate: shellAwareModuleEntry(
      routeName: AppRoutes.websiteCreate,
      defaultBuilder: (_, _) => const WebsiteCreateFlowPage(),
    ),
    AppRoutes.websiteEdit: shellAwareModuleEntry(
      routeName: AppRoutes.websiteEdit,
      defaultBuilder: (_, settings) {
        final arg =
            readRouteArg<Map<String, dynamic>>(settings.arguments) ?? const {};
        final websiteId = arg['websiteId'] as int?;
        if (websiteId == null) {
          return const NotFoundPage();
        }
        return WebsiteCreateFlowPage.edit(websiteId: websiteId);
      },
    ),
    AppRoutes.websiteDetail: shellAwareModuleEntry(
      routeName: AppRoutes.websiteDetail,
      defaultBuilder: (_, settings) {
        final arg =
            readRouteArg<Map<String, dynamic>>(settings.arguments) ?? const {};
        final websiteId = arg['websiteId'] as int?;
        if (websiteId == null) {
          return const NotFoundPage();
        }
        return WebsiteDetailPage(websiteId: websiteId);
      },
    ),
    AppRoutes.websiteConfigCenter: shellAwareModuleEntry(
      routeName: AppRoutes.websiteConfigCenter,
      defaultBuilder: (_, settings) {
        final arg =
            readRouteArg<Map<String, dynamic>>(settings.arguments) ?? const {};
        final websiteId = arg['websiteId'] as int?;
        if (websiteId == null) {
          return const NotFoundPage();
        }
        return WebsiteConfigCenterPage(
          websiteId: websiteId,
          displayName: arg['displayName'] as String?,
        );
      },
    ),
    AppRoutes.websiteRoutingRules: shellAwareModuleEntry(
      routeName: AppRoutes.websiteRoutingRules,
      defaultBuilder: (_, settings) {
        final arg =
            readRouteArg<Map<String, dynamic>>(settings.arguments) ?? const {};
        final websiteId = arg['websiteId'] as int?;
        if (websiteId == null) {
          return const NotFoundPage();
        }
        return WebsiteRoutingRulesPage(
          websiteId: websiteId,
          displayName: arg['displayName'] as String?,
        );
      },
    ),
    AppRoutes.websiteSecurityAccess: shellAwareModuleEntry(
      routeName: AppRoutes.websiteSecurityAccess,
      defaultBuilder: (_, settings) {
        final arg =
            readRouteArg<Map<String, dynamic>>(settings.arguments) ?? const {};
        final websiteId = arg['websiteId'] as int?;
        if (websiteId == null) {
          return const NotFoundPage();
        }
        return WebsiteSecurityAccessPage(
          websiteId: websiteId,
          displayName: arg['displayName'] as String?,
        );
      },
    ),
    AppRoutes.websiteDomains: shellAwareModuleEntry(
      routeName: AppRoutes.websiteDomains,
      defaultBuilder: (_, settings) {
        final arg =
            readRouteArg<Map<String, dynamic>>(settings.arguments) ?? const {};
        final websiteId = arg['websiteId'] as int?;
        if (websiteId == null) {
          return const NotFoundPage();
        }
        return WebsiteDomainPage(
          websiteId: websiteId,
          primaryDomain: arg['primaryDomain'] as String?,
        );
      },
    ),
    AppRoutes.websiteSiteSsl: shellAwareModuleEntry(
      routeName: AppRoutes.websiteSiteSsl,
      defaultBuilder: (_, settings) {
        final arg =
            readRouteArg<Map<String, dynamic>>(settings.arguments) ?? const {};
        final websiteId = arg['websiteId'] as int?;
        if (websiteId == null) {
          return const NotFoundPage();
        }
        return WebsiteSiteSslPage(
          websiteId: websiteId,
          displayName: arg['displayName'] as String?,
        );
      },
    ),
    AppRoutes.websiteSslCenter: shellAwareModuleEntry(
      routeName: AppRoutes.websiteSslCenter,
      defaultBuilder: (_, settings) {
        final arg =
            readRouteArg<Map<String, dynamic>>(settings.arguments) ?? const {};
        return WebsiteSslCenterPage(
          initialWebsiteId: arg['websiteId'] as int?,
        );
      },
    ),
    AppRoutes.websiteCertificateDetail: shellAwareModuleEntry(
      routeName: AppRoutes.websiteCertificateDetail,
      defaultBuilder: (_, settings) {
        final arg =
            readRouteArg<Map<String, dynamic>>(settings.arguments) ?? const {};
        final certificateId = arg['certificateId'] as int?;
        if (certificateId == null) {
          return const NotFoundPage();
        }
        return WebsiteCertificateDetailPage(certificateId: certificateId);
      },
    ),
    AppRoutes.websiteDnsRecords: shellAwareModuleEntry(
      routeName: AppRoutes.websiteDnsRecords,
      defaultBuilder: (_, settings) {
        final arg =
            readRouteArg<Map<String, dynamic>>(settings.arguments) ?? const {};
        final accountId = arg['accountId'] as int?;
        if (accountId == null) {
          return const NotFoundPage();
        }
        return WebsiteDnsRecordsPage(
          accountId: accountId,
          accountName: arg['accountName']?.toString() ?? '',
          accountType: arg['accountType']?.toString() ?? '',
        );
      },
    ),
    AppRoutes.websiteTemplates: shellAwareModuleEntry(
      routeName: AppRoutes.websiteTemplates,
      defaultBuilder: (_, _) =>
          ChangeNotifierProvider<WebsiteTemplateProvider>(
        create: (_) => WebsiteTemplateProvider(),
        child: const WebsiteTemplatesPage(),
      ),
    ),
    AppRoutes.websiteTemplateForm: shellAwareModuleEntry(
      routeName: AppRoutes.websiteTemplateForm,
      defaultBuilder: (_, settings) {
        final arg =
            readRouteArg<Map<String, dynamic>>(settings.arguments) ?? const {};
        return ChangeNotifierProvider<WebsiteTemplateProvider>(
          create: (_) => WebsiteTemplateProvider(),
          child: WebsiteTemplateFormPage(
            templateId: arg['templateId'] as int?,
          ),
        );
      },
    ),
    AppRoutes.websiteTemplateOutputs: shellAwareModuleEntry(
      routeName: AppRoutes.websiteTemplateOutputs,
      defaultBuilder: (_, settings) {
        final arg =
            readRouteArg<Map<String, dynamic>>(settings.arguments) ?? const {};
        return ChangeNotifierProvider<WebsiteTemplateProvider>(
          create: (_) => WebsiteTemplateProvider(),
          child: WebsiteTemplateOutputsPage(
            templateId: arg['templateId'] as int?,
          ),
        );
      },
    ),
    AppRoutes.websiteTemplateOutputCreate: shellAwareModuleEntry(
      routeName: AppRoutes.websiteTemplateOutputCreate,
      defaultBuilder: (_, settings) {
        final arg =
            readRouteArg<Map<String, dynamic>>(settings.arguments) ?? const {};
        final templateId = arg['templateId'] as int?;
        if (templateId == null) {
          return const NotFoundPage();
        }
        return ChangeNotifierProvider<WebsiteTemplateProvider>(
          create: (_) => WebsiteTemplateProvider(),
          child: WebsiteTemplateOutputCreatePage(templateId: templateId),
        );
      },
    ),
    AppRoutes.websiteHttps: _websiteSubPageEntry(
      AppRoutes.websiteHttps,
      (id, name) => WebsiteHttpsPage(websiteId: id, displayName: name),
    ),
    AppRoutes.websiteRedirect: _websiteSubPageEntry(
      AppRoutes.websiteRedirect,
      (id, name) => WebsiteRedirectPage(websiteId: id, displayName: name),
    ),
    AppRoutes.websiteCors: _websiteSubPageEntry(
      AppRoutes.websiteCors,
      (id, name) =>
          WebsiteToggleConfigPage.cors(websiteId: id, displayName: name),
    ),
    AppRoutes.websiteLeech: _websiteSubPageEntry(
      AppRoutes.websiteLeech,
      (id, name) =>
          WebsiteToggleConfigPage.leech(websiteId: id, displayName: name),
    ),
    AppRoutes.websiteLog: _websiteSubPageEntry(
      AppRoutes.websiteLog,
      (id, name) => WebsiteLogPage(websiteId: id, displayName: name),
    ),
    AppRoutes.websiteAuthBasic: _websiteSubPageEntry(
      AppRoutes.websiteAuthBasic,
      (id, name) => WebsiteAuthBasicPage(websiteId: id, displayName: name),
    ),
    AppRoutes.websiteResource: _websiteSubPageEntry(
      AppRoutes.websiteResource,
      (id, name) => WebsiteResourcePage(websiteId: id, displayName: name),
    ),
    AppRoutes.websiteLoadBalancer: _websiteSubPageEntry(
      AppRoutes.websiteLoadBalancer,
      (id, name) => WebsiteLoadBalancerPage(websiteId: id, displayName: name),
    ),
    AppRoutes.openrestyCenter: shellAwareModuleEntry(
      routeName: AppRoutes.openrestyCenter,
      defaultBuilder: (_, _) => const OpenRestyPage(),
    ),
    AppRoutes.openrestySourceEditor: shellAwareModuleEntry(
      routeName: AppRoutes.openrestySourceEditor,
      defaultBuilder: (_, settings) {
        final arg =
            readRouteArg<Map<String, dynamic>>(settings.arguments) ?? const {};
        return ChangeNotifierProvider(
          create: (_) => OpenRestyProvider()..loadAll(),
          child: OpenRestySourceEditorPage(
            initialContent: arg['initialContent'] as String?,
          ),
        );
      },
    ),
  };
}

RouteEntry _websiteSubPageEntry(
  String routeName,
  Widget Function(int websiteId, String displayName) build,
) {
  return shellAwareModuleEntry(
    routeName: routeName,
    defaultBuilder: (_, settings) {
      final arg =
          readRouteArg<Map<String, dynamic>>(settings.arguments) ?? const {};
      final websiteId = arg['websiteId'] as int?;
      if (websiteId == null) {
        return const NotFoundPage();
      }
      return build(websiteId, arg['displayName']?.toString() ?? '');
    },
  );
}
