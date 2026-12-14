import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:onepanel_client/config/app_route_constants.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/shared/shell/controllers/current_server_controller.dart';
import 'package:onepanel_client/shared/shell/shell_navigation.dart';
import 'package:onepanel_client/shared/shell/widgets/server_aware_page_scaffold.dart';

import 'providers/firewall_status_provider.dart';
import 'providers/firewall_rule_list_provider.dart';
import 'package:onepanel_client/core/services/firewall/firewall_service.dart';
import 'firewall_status_tab.dart';
import 'firewall_ip_tab.dart';
import 'firewall_port_tab.dart';
import 'firewall_rules_tab.dart';

class FirewallPage extends StatelessWidget {
  const FirewallPage({
    super.key,
    this.initialTab = 0,
    this.service,
  });

  final int initialTab;

  /// 数据服务，缺省时每个页签自行创建；用例注入固定数据来源。
  final FirewallServiceInterface? service;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final serverId = context.watch<CurrentServerController>().currentServerId;
    final tabs = [
      Tab(text: l10n.firewallTabStatus),
      Tab(text: l10n.firewallTabRules),
      Tab(text: l10n.firewallTabIps),
      Tab(text: l10n.firewallTabPorts),
    ];
    return DefaultTabController(
      length: tabs.length,
      initialIndex:
          initialTab >= 0 && initialTab < tabs.length ? initialTab : 0,
      child: ServerAwarePageScaffold(
        title: l10n.serverModuleFirewall,
        actions: [
          IconButton(
            icon: const Icon(Icons.shield_outlined),
            tooltip: l10n.firewallV2Title,
            onPressed: () => openRouteRespectingShell(
              context,
              AppRoutes.firewallV2,
            ),
          ),
        ],
        bottom: TabBar(
          indicatorPadding: const EdgeInsets.symmetric(
            horizontal: 3,
            vertical: 6,
          ),
          tabs: tabs,
        ),
        body: KeyedSubtree(
          key: ValueKey('firewall:${serverId ?? 'none'}'),
          child: MultiProvider(
            providers: [
              ChangeNotifierProvider(
                create: (_) => FirewallStatusProvider(service: service),
              ),
              ChangeNotifierProvider(
                create: (_) => FirewallRulesProvider(service: service),
              ),
              ChangeNotifierProvider(
                create: (_) => FirewallIpProvider(service: service),
              ),
              ChangeNotifierProvider(
                create: (_) => FirewallPortsProvider(service: service),
              ),
            ],
            child: const TabBarView(
              children: [
                FirewallStatusTab(),
                FirewallRulesTab(),
                FirewallIpTab(),
                FirewallPortTab(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
