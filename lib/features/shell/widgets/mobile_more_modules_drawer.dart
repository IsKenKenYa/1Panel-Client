import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:onepanel_client/config/app_router.dart';
import 'package:onepanel_client/core/config/api_config.dart';
import 'package:onepanel_client/core/config/release_channel_config.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/theme/app_theme.dart';
import 'package:onepanel_client/features/server/widgets/panel_brand_icon.dart';
import 'package:onepanel_client/shared/shell/controllers/current_server_controller.dart';
import 'package:onepanel_client/shared/shell/models/client_module.dart';
import 'package:onepanel_client/shared/shell/shell_navigation.dart';
import 'package:onepanel_client/features/shell/widgets/channel_watermark_badge_widget.dart';
import 'package:onepanel_client/shared/shell/widgets/mobile_pinned_modules_customizer_sheet.dart';
import 'package:onepanel_client/shared/shell/widgets/server_switcher_action.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';
import 'package:kenpanel_design_tokens/generated_design_tokens.dart';
import 'package:provider/provider.dart';

class MobileMoreModulesDrawer extends StatelessWidget {
  const MobileMoreModulesDrawer({
    super.key,
    required this.modules,
    required this.pinnedModules,
    required this.selectedModule,
    required this.hasServer,
    required this.onModuleTap,
    required this.onClose,
    required this.onManageServers,
    this.currentServer,
    this.onRouteTap,
  });

  final List<ClientModule> modules;
  final List<ClientModule> pinnedModules;
  final ClientModule selectedModule;
  final bool hasServer;
  final ValueChanged<ClientModule> onModuleTap;
  final VoidCallback onClose;
  final VoidCallback onManageServers;
  final ApiConfig? currentServer;
  final ValueChanged<String>? onRouteTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final resolvedServer =
        currentServer ?? context.watch<CurrentServerController?>()?.currentServer;
    final effectiveHasServer = hasServer || resolvedServer != null;
    final showOnePanelQuickLinks =
        effectiveHasServer && supportsOnePanelModules(resolvedServer?.panelType);

    return Drawer(
      width: math.min(360, MediaQuery.sizeOf(context).width * 0.86),
      backgroundColor: scheme.surface,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppDesignTokens.spacingLg,
                AppDesignTokens.spacingSm,
                AppDesignTokens.spacingSm,
                AppDesignTokens.spacingSm,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Flexible(
                          child: Semantics(
                            header: true,
                            child: Text(
                              l10n.commonMore,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                        if (AppReleaseChannelConfig.isPreviewFamily) ...[
                          const SizedBox(width: AppDesignTokens.spacingSm),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: scheme.secondaryContainer,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              ChannelWatermarkBadgeWidget.labelOf(context),
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: scheme.onSecondaryContainer,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: onClose,
                    tooltip: l10n.commonClose,
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            Divider(
              height: 1,
              color: scheme.outlineVariant.withValues(alpha: 0.55),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  AppDesignTokens.spacingMd,
                  AppDesignTokens.spacingMd,
                  AppDesignTokens.spacingMd,
                  AppDesignTokens.spacingLg,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                  _ServerContextCard(
                    server: resolvedServer,
                    hasServer: effectiveHasServer,
                    onSwitchServer: () {
                      onClose();
                      ServerSwitcherAction.showServerPicker(context);
                    },
                  ),
                  const SizedBox(height: AppDesignTokens.spacingLg),
                  if (pinnedModules.isNotEmpty) ...[
                    SectionCard(
                      title: l10n.shellPinnedModulesTitle,
                      action: TextButton.icon(
                        onPressed: () =>
                            showMobilePinnedModulesCustomizerSheet(context),
                        icon: const Icon(Icons.tune_rounded, size: 18),
                        label: Text(l10n.shellPinnedModulesCustomize),
                      ),
                      padding: const EdgeInsets.all(AppDesignTokens.spacingSm),
                      child: Row(
                        children: [
                          for (final (index, module) in pinnedModules.indexed) ...[
                            if (index > 0)
                              const SizedBox(width: AppDesignTokens.spacingSm),
                            Expanded(
                              child: _PinnedModuleQuickTile(
                                module: module,
                                selected: module == selectedModule,
                                enabled: !module.requiresServer ||
                                    effectiveHasServer,
                                onTap: () => onModuleTap(module),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: AppDesignTokens.spacingLg),
                  ],
                  if (modules.isEmpty)
                    SectionCard(
                      title: l10n.serverModulesTitle,
                      padding: AppDesignTokens.cardPadding,
                      child: Text(
                        l10n.commonEmpty,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    )
                  else
                    SectionEntryList(
                      title: l10n.serverModulesTitle,
                      items: [
                        for (final module in modules)
                          _buildClientModuleEntry(
                            context,
                            module,
                            enabled:
                                !module.requiresServer || effectiveHasServer,
                          ),
                      ],
                    ),
                  if (showOnePanelQuickLinks) ...[
                    const SizedBox(height: AppDesignTokens.spacingLg),
                    SectionEntryList(
                      title: l10n.operationsCenterSystemSectionTitle,
                      items: _buildQuickRouteEntries(context),
                    ),
                  ],
                ],
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(
                AppDesignTokens.spacingMd,
                AppDesignTokens.spacingSm,
                AppDesignTokens.spacingMd,
                AppDesignTokens.spacingMd,
              ),
              decoration: BoxDecoration(
                color: scheme.surface,
                border: Border(
                  top: BorderSide(
                    color: scheme.outlineVariant.withValues(alpha: 0.55),
                  ),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: onManageServers,
                      icon: const Icon(Icons.dns_outlined, size: 18),
                      label: Text(
                        l10n.serverPageTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppDesignTokens.spacingSm),
                  Expanded(
                    child: FilledButton.tonalIcon(
                      onPressed: () => onModuleTap(ClientModule.settings),
                      icon: const Icon(Icons.settings_outlined, size: 18),
                      label: Text(
                        l10n.navSettings,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  SectionEntryItem _buildClientModuleEntry(
    BuildContext context,
    ClientModule module, {
    required bool enabled,
  }) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final selected = module == selectedModule;
    return SectionEntryItem(
      title: module.label(l10n),
      icon: enabled ? module.icon : Icons.lock_outlined,
      iconColor: enabled ? module.accentColor : scheme.outline,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (selected)
            Padding(
              padding: const EdgeInsets.only(right: AppDesignTokens.spacingXs),
              child: Icon(
                Icons.check_circle_rounded,
                size: 18,
                color: scheme.primary,
              ),
            ),
          Icon(
            Icons.chevron_right_rounded,
            size: 20,
            color: selected ? scheme.primary : scheme.onSurfaceVariant,
          ),
        ],
      ),
      onTap: () => onModuleTap(module),
    );
  }

  List<SectionEntryItem> _buildQuickRouteEntries(BuildContext context) {
    final l10n = context.l10n;
    void openRoute(String route) {
      final handler = onRouteTap;
      if (handler != null) {
        handler(route);
        return;
      }
      onClose();
      openRouteRespectingShell(context, route);
    }

    return [
      SectionEntryItem(
        title: l10n.dashboardTitle,
        icon: Icons.dashboard_outlined,
        iconColor: GeneratedDesignTokens.moduleDashboard,
        onTap: () => openRoute(AppRoutes.dashboard),
      ),
      SectionEntryItem(
        title: l10n.operationsCenterServerEntryTitle,
        icon: Icons.space_dashboard_outlined,
        iconColor: GeneratedDesignTokens.moduleOperations,
        onTap: () => openRoute(AppRoutes.operations),
      ),
      SectionEntryItem(
        title: l10n.serverModuleDatabases,
        icon: Icons.storage_outlined,
        iconColor: GeneratedDesignTokens.moduleDatabases,
        onTap: () => openRoute(AppRoutes.databases),
      ),
      SectionEntryItem(
        title: l10n.serverModuleMonitoring,
        icon: Icons.monitor_heart_outlined,
        iconColor: GeneratedDesignTokens.moduleMonitoring,
        onTap: () => openRoute(AppRoutes.monitoring),
      ),
      SectionEntryItem(
        title: l10n.serverModuleFirewall,
        icon: Icons.shield_outlined,
        iconColor: GeneratedDesignTokens.moduleFirewall,
        onTap: () => openRoute(AppRoutes.firewall),
      ),
      SectionEntryItem(
        title: l10n.serverModuleTerminal,
        icon: Icons.terminal_outlined,
        iconColor: GeneratedDesignTokens.moduleTerminal,
        onTap: () => openRoute(AppRoutes.terminal),
      ),
      SectionEntryItem(
        title: l10n.serverModuleSystemSettings,
        icon: Icons.settings_applications_outlined,
        iconColor: GeneratedDesignTokens.moduleSettings,
        onTap: () => openRoute(AppRoutes.systemSettings),
      ),
    ];
  }
}

class _ServerContextCard extends StatelessWidget {
  const _ServerContextCard({
    required this.server,
    required this.hasServer,
    required this.onSwitchServer,
  });

  final ApiConfig? server;
  final bool hasServer;
  final VoidCallback onSwitchServer;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    if (!hasServer || server == null) {
      return SectionCard(
        padding: AppDesignTokens.cardPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                const SectionEntryIconBadge(
                  icon: Icons.dns_outlined,
                  color: AppDesignTokens.accentBlue,
                ),
                const SizedBox(width: AppDesignTokens.spacingMd),
                Expanded(
                  child: Text(
                    l10n.noServerSelectedDescription,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppDesignTokens.spacingMd),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: FilledButton.tonalIcon(
                onPressed: onSwitchServer,
                icon: const Icon(Icons.swap_horiz_rounded, size: 18),
                label: Text(l10n.serverActionSwitch),
              ),
            ),
          ],
        ),
      );
    }

    return Semantics(
      button: true,
      label: '${l10n.serverActionSwitch}: ${server!.name}',
      child: Material(
        color: AppTheme.cardSurface(scheme),
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDesignTokens.radiusLg),
          side: BorderSide(
            color: scheme.outlineVariant.withValues(alpha: 0.6),
          ),
        ),
        child: InkWell(
          onTap: onSwitchServer,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 60),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppDesignTokens.spacingMd,
                vertical: AppDesignTokens.spacingSm + 2,
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: scheme.primaryContainer.withValues(alpha: 0.72),
                      borderRadius: BorderRadius.circular(
                        AppDesignTokens.radiusSm,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: PanelBrandIcon(
                      panelType: server!.panelType,
                      size: 20,
                      color: scheme.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(width: AppDesignTokens.spacingMd),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          server!.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          server!.url,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppDesignTokens.spacingXs),
                  Icon(
                    Icons.unfold_more_rounded,
                    size: 20,
                    color: scheme.onSurfaceVariant,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PinnedModuleQuickTile extends StatelessWidget {
  const _PinnedModuleQuickTile({
    required this.module,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final ClientModule module;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final label = module.label(l10n);

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        color: selected
            ? scheme.secondaryContainer.withValues(alpha: 0.7)
            : scheme.surfaceContainerLow,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDesignTokens.radiusMd),
          side: BorderSide(
            color: selected
                ? scheme.primary.withValues(alpha: 0.55)
                : scheme.outlineVariant.withValues(alpha: 0.45),
          ),
        ),
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: kMinInteractiveDimension,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppDesignTokens.spacingSm + 2,
                vertical: AppDesignTokens.spacingSm,
              ),
              child: Row(
                children: [
                  SectionEntryIconBadge(
                    icon: enabled ? module.icon : Icons.lock_outlined,
                    color: enabled ? module.accentColor : scheme.outline,
                  ),
                  const SizedBox(width: AppDesignTokens.spacingSm),
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                        color: selected
                            ? scheme.onSecondaryContainer
                            : scheme.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
