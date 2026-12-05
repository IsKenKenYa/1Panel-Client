import 'package:flutter/material.dart';
import 'package:onepanel_client/core/config/release_channel_config.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/features/server/widgets/panel_brand_icon.dart';
import 'package:onepanel_client/features/shell/controllers/current_server_controller.dart';
import 'package:onepanel_client/features/shell/models/client_module.dart';
import 'package:onepanel_client/features/shell/widgets/channel_watermark_badge_widget.dart';
import 'package:onepanel_client/features/shell/widgets/server_switcher_action.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';
import 'package:onepanel_client/features/shell/widgets/navigation/app_navigation_icon.dart';
import 'package:provider/provider.dart';

List<NavigationRailDestination> shellRailDestinations(
  BuildContext context,
  List<ClientModule> modules, {
  required bool hasServer,
  bool animateIcons = false,
}) {
  final disabledColor =
      Theme.of(context).colorScheme.onSurfaceVariant.withValues(alpha: 0.42);
  Widget icon(ClientModule module, bool selected) {
    final child = Icon(
      selected ? module.selectedIcon : module.icon,
      key: ValueKey((module, selected)),
      color: module.requiresServer && !hasServer ? disabledColor : null,
    );
    return animateIcons ? AppNavigationIcon(child: child) : child;
  }

  return [
    for (final module in modules)
      NavigationRailDestination(
        icon: icon(module, false),
        selectedIcon: icon(module, true),
        label: Text(module.label(context.l10n)),
      ),
  ];
}

class ShellRailNavigation extends StatelessWidget {
  const ShellRailNavigation({
    super.key,
    required this.modules,
    required this.selectedModule,
    required this.hasServer,
    required this.onSelect,
  });

  final List<ClientModule> modules;
  final ClientModule selectedModule;
  final bool hasServer;
  final ValueChanged<ClientModule> onSelect;

  @override
  Widget build(BuildContext context) {
    final selectedIndex =
        modules.indexOf(selectedModule).clamp(0, modules.length - 1);

    return NavigationRail(
      scrollable: true,
      selectedIndex: selectedIndex,
      onDestinationSelected: (index) => onSelect(modules[index]),
      labelType: NavigationRailLabelType.all,
      destinations: shellRailDestinations(
        context, modules, hasServer: hasServer, animateIcons: true,
      ),
    );
  }
}

class ShellSidebarNavigation extends StatelessWidget {
  const ShellSidebarNavigation({
    super.key,
    required this.modules,
    required this.selectedModule,
    required this.hasServer,
    required this.onSelect,
  });

  final List<ClientModule> modules;
  final ClientModule selectedModule;
  final bool hasServer;
  final ValueChanged<ClientModule> onSelect;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final currentServer =
        context.watch<CurrentServerController?>()?.currentServer;

    return SafeArea(
      right: false,
      child: Container(
        width: 264,
        color: scheme.surface,
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 20),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.appName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (AppReleaseChannelConfig.isPreviewFamily)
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
              ),
              if (currentServer != null) ...[
                const SizedBox(height: AppDesignTokens.spacingMd),
                Semantics(
                  button: true,
                  label: '${l10n.serverActionSwitch}: ${currentServer.name}',
                  child: Material(
                    color: scheme.surfaceContainerLow,
                    clipBehavior: Clip.antiAlias,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                        AppDesignTokens.radiusMd,
                      ),
                      side: BorderSide(
                        color: scheme.outlineVariant.withValues(alpha: 0.55),
                      ),
                    ),
                    child: InkWell(
                      onTap: () => ServerSwitcherAction.showServerPicker(
                        context,
                      ),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          minHeight: kMinInteractiveDimension,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 8,
                          ),
                          child: Row(
                            children: [
                              PanelBrandIcon(
                                panelType: currentServer.panelType,
                                size: 18,
                                color: scheme.primary,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  currentServer.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.labelLarge?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              Icon(
                                Icons.unfold_more_rounded,
                                size: 16,
                                color: scheme.onSurfaceVariant,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: AppDesignTokens.spacingLg),
              for (final module in modules)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: _SidebarModuleItem(
                    module: module,
                    selected: module == selectedModule,
                    enabled: !module.requiresServer || hasServer,
                    onTap: () => onSelect(module),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SidebarModuleItem extends StatelessWidget {
  const _SidebarModuleItem({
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
      enabled: enabled,
      label: label,
      child: Material(
        color: selected
            ? scheme.secondaryContainer.withValues(alpha: 0.72)
            : Colors.transparent,
        clipBehavior: Clip.antiAlias,
        borderRadius: BorderRadius.circular(AppDesignTokens.radiusLg),
        child: InkWell(
          onTap: enabled ? onTap : null,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: kMinInteractiveDimension,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppDesignTokens.spacingMd,
                vertical: AppDesignTokens.spacingSm,
              ),
              child: Row(
                children: [
                  AppNavigationIcon(
                    child: SectionEntryIconBadge(
                      icon: selected ? module.selectedIcon : module.icon,
                      color: enabled ? module.accentColor : scheme.outline,
                    ),
                  ),
                  const SizedBox(width: AppDesignTokens.spacingMd),
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                        color: !enabled
                            ? scheme.onSurfaceVariant.withValues(alpha: 0.52)
                            : selected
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
