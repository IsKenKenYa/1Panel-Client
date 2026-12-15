// 防火墙管理相关路由。
import 'package:flutter/material.dart';
import 'package:onepanel_client/config/app_route_constants.dart';
import 'package:onepanel_client/config/app_router_pages.dart';
import 'package:onepanel_client/config/routes/route_entry_helpers.dart';
import 'package:onepanel_client/features/firewall/firewall_page.dart';
import 'package:onepanel_client/features/firewall/firewall_rule_form_page.dart';
import 'package:onepanel_client/features/firewall/pages/firewall_v2_page.dart';
import 'package:onepanel_client/features/firewall/pages/firewall_v2_section_page.dart';
import 'package:onepanel_client/features/firewall/providers/firewall_v2_provider.dart';
import 'package:onepanel_client/ui/routing/route_registry.dart';
import 'package:provider/provider.dart';

Map<String, RouteEntry> buildFirewallRouteEntries() {
  return <String, RouteEntry>{
    AppRoutes.firewall: shellAwareModuleEntry(
      routeName: AppRoutes.firewall,
      defaultBuilder: (_, __) => const FirewallPage(),
    ),
    AppRoutes.firewallRules: shellAwareModuleEntry(
      routeName: AppRoutes.firewallRules,
      defaultBuilder: (_, __) => const FirewallPage(initialTab: 1),
    ),
    AppRoutes.firewallIps: shellAwareModuleEntry(
      routeName: AppRoutes.firewallIps,
      defaultBuilder: (_, __) => const FirewallPage(initialTab: 2),
    ),
    AppRoutes.firewallPorts: shellAwareModuleEntry(
      routeName: AppRoutes.firewallPorts,
      defaultBuilder: (_, __) => const FirewallPage(initialTab: 3),
    ),
    AppRoutes.firewallRuleForm: shellAwareModuleEntry(
      routeName: AppRoutes.firewallRuleForm,
      defaultBuilder: (_, settings) {
        final arg = settings.arguments;
        if (arg is FirewallRuleFormArguments) {
          return FirewallRuleFormPage(arguments: arg);
        }
        return const NotFoundPage();
      },
    ),
    AppRoutes.firewallV2: shellAwareModuleEntry(
      routeName: AppRoutes.firewallV2,
      defaultBuilder: (_, __) => const FirewallV2Page(),
    ),
    AppRoutes.firewallV2Rules: shellAwareModuleEntry(
      routeName: AppRoutes.firewallV2Rules,
      defaultBuilder: (_, __) => _firewallV2Section(
        FirewallV2Section.rules,
      ),
    ),
    AppRoutes.firewallV2Forward: shellAwareModuleEntry(
      routeName: AppRoutes.firewallV2Forward,
      defaultBuilder: (_, __) => _firewallV2Section(
        FirewallV2Section.forward,
      ),
    ),
    AppRoutes.firewallV2Docker: shellAwareModuleEntry(
      routeName: AppRoutes.firewallV2Docker,
      defaultBuilder: (_, __) => _firewallV2Section(
        FirewallV2Section.docker,
      ),
    ),
    AppRoutes.firewallV2Settings: shellAwareModuleEntry(
      routeName: AppRoutes.firewallV2Settings,
      defaultBuilder: (_, __) => _firewallV2Section(
        FirewallV2Section.settings,
      ),
    ),
  };
}

Widget _firewallV2Section(FirewallV2Section section) {
  return ChangeNotifierProvider<FirewallV2Provider>(
    create: (_) => FirewallV2Provider(),
    child: FirewallV2SectionPage(section: section),
  );
}
