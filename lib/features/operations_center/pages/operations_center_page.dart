import 'package:flutter/material.dart';
import 'package:onepanel_client/core/layout/adaptive_layout.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/config/app_router.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/features/shell/shell_navigation.dart';
import 'package:onepanel_client/features/shell/widgets/server_aware_page_scaffold.dart';
import 'package:onepanel_client/shared/widgets/section_card.dart';

class OperationsCenterPage extends StatelessWidget {
  const OperationsCenterPage({super.key});

  static const String automationSectionKey = 'operations-section-automation';
  static const String runtimeSectionKey = 'operations-section-runtime';
  static const String systemSectionKey = 'operations-section-system';
  static const String commandsEntryKey = 'operations-entry-commands';
  static const String runtimesEntryKey = 'operations-entry-runtimes';
  static const String groupsEntryKey = 'operations-entry-groups';
  static const String hostAssetsEntryKey = 'operations-entry-host-assets';
  static const String toolboxEntryKey = 'operations-entry-toolbox';

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final sections = <_OperationsSection>[
      _OperationsSection(
        id: 'automation',
        title: l10n.operationsCenterAutomationSectionTitle,
        description: l10n.operationsCenterAutomationSectionDescription,
        entries: [
          _OperationEntry(
            routeId: 'cronjobs',
            title: l10n.operationsCronjobsTitle,
            route: AppRoutes.cronjobs,
            icon: Icons.schedule_outlined,
            iconColor: AppDesignTokens.accentOrange,
          ),
          _OperationEntry(
            routeId: 'scripts',
            title: l10n.operationsScriptsTitle,
            route: AppRoutes.scripts,
            icon: Icons.code_outlined,
            iconColor: AppDesignTokens.accentIndigo,
          ),
          _OperationEntry(
            routeId: 'commands',
            title: l10n.operationsCommandsTitle,
            route: AppRoutes.commands,
            icon: Icons.terminal_outlined,
            iconColor: AppDesignTokens.accentCyan,
          ),
          _OperationEntry(
            routeId: 'backups',
            title: l10n.operationsBackupsTitle,
            route: AppRoutes.backups,
            icon: Icons.backup_outlined,
            iconColor: AppDesignTokens.accentBlue,
          ),
        ],
      ),
      _OperationsSection(
        id: 'runtime',
        title: l10n.operationsCenterRuntimeSectionTitle,
        description: l10n.operationsCenterRuntimeSectionDescription,
        entries: [
          _OperationEntry(
            routeId: 'runtimes',
            title: l10n.operationsRuntimesTitle,
            route: AppRoutes.runtimes,
            icon: Icons.memory_outlined,
            iconColor: AppDesignTokens.accentPurple,
          ),
        ],
      ),
      _OperationsSection(
        id: 'system',
        title: l10n.operationsCenterSystemSectionTitle,
        description: l10n.operationsCenterSystemSectionDescription,
        entries: [
          _OperationEntry(
            routeId: 'groups',
            title: l10n.operationsGroupCenterTitle,
            route: AppRoutes.groupCenter,
            icon: Icons.folder_copy_outlined,
            iconColor: AppDesignTokens.accentTeal,
          ),
          _OperationEntry(
            routeId: 'host-assets',
            title: l10n.operationsHostAssetsTitle,
            route: AppRoutes.hostAssets,
            icon: Icons.dns_outlined,
            iconColor: AppDesignTokens.accentBlue,
          ),
          _OperationEntry(
            routeId: 'ssh',
            title: l10n.operationsSshTitle,
            route: AppRoutes.ssh,
            icon: Icons.key_outlined,
            iconColor: AppDesignTokens.warning,
          ),
          _OperationEntry(
            routeId: 'processes',
            title: l10n.operationsProcessesTitle,
            route: AppRoutes.processes,
            icon: Icons.monitor_heart_outlined,
            iconColor: AppDesignTokens.accentPink,
          ),
          _OperationEntry(
            routeId: 'logs',
            title: l10n.operationsLogsTitle,
            route: AppRoutes.logs,
            icon: Icons.article_outlined,
            iconColor: AppDesignTokens.accentCyan,
          ),
          _OperationEntry(
            routeId: 'alert',
            title: l10n.alertPageTitle,
            route: AppRoutes.alert,
            icon: Icons.notifications_active_outlined,
            iconColor: AppDesignTokens.danger,
          ),
          _OperationEntry(
            routeId: 'toolbox',
            title: l10n.operationsToolboxTitle,
            route: AppRoutes.toolbox,
            icon: Icons.handyman_outlined,
            iconColor: AppDesignTokens.success,
          ),
        ],
      ),
    ];

    final spec = AdaptiveLayoutSpec.of(context);
    return ServerAwarePageScaffold(
      title: l10n.operationsCenterPageTitle,
      body: AdaptiveWidthContainer(
        maxWidth: spec.contentMaxWidth,
        child: ListView(
          padding: spec.pagePadding,
          children: [
            SectionCard(
              padding: AppDesignTokens.cardPadding,
              child: ExpressiveHint(
                icon: Icons.hub_outlined,
                message: l10n.operationsCenterIntro,
              ),
            ),
            const SizedBox(height: 16),
            for (final section in sections) ...[
              SectionEntryList(
                titleKey: Key('operations-section-${section.id}'),
                title: section.title,
                description: section.description,
                items: [
                  for (final entry in section.entries)
                    SectionEntryItem(
                      key: Key('operations-entry-${entry.routeId}'),
                      title: entry.title,
                      icon: entry.icon,
                      iconColor: entry.iconColor,
                      onTap: () =>
                          openRouteRespectingShell(context, entry.route),
                    ),
                ],
              ),
              const SizedBox(height: 20),
            ],
          ],
        ),
      ),
    );
  }
}

class _OperationsSection {
  const _OperationsSection({
    required this.id,
    required this.title,
    required this.description,
    required this.entries,
  });

  final String id;
  final String title;
  final String description;
  final List<_OperationEntry> entries;
}

class _OperationEntry {
  const _OperationEntry({
    required this.routeId,
    required this.title,
    required this.route,
    required this.icon,
    this.iconColor,
  });

  final String routeId;
  final String title;
  final String route;
  final IconData icon;
  final Color? iconColor;
}
