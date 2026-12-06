import 'package:flutter/material.dart';
import 'package:glass/glass.dart';
import 'package:onepanel_client/core/config/release_channel_config.dart';
import 'package:onepanel_client/core/services/app_settings_controller.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:provider/provider.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/layout/adaptive_layout.dart';
import 'package:onepanel_client/core/theme/ui_render_policy.dart';
import 'package:onepanel_client/core/utils/platform_utils.dart';
import 'package:onepanel_client/features/server/widgets/panel_brand_icon.dart';
import 'package:onepanel_client/features/shell/controllers/current_server_controller.dart';
import 'package:onepanel_client/features/shell/models/client_module.dart';
import 'package:onepanel_client/features/shell/widgets/adaptive_shell_navigation_widget.dart';
import 'package:onepanel_client/features/shell/widgets/channel_watermark_badge_widget.dart';
import 'package:onepanel_client/features/shell/widgets/server_switcher_action.dart';

enum DesktopNavigationPlacement {
  drawer,
  rail,
  sidebar;

  static DesktopNavigationPlacement of(BuildContext context) {
    final spec = AdaptiveLayoutSpec.of(context);
    if (spec.isPhone ||
        PlatformUtils.inputDeviceKinds(context) == InputDeviceKind.touch) {
      return drawer;
    }
    return spec.width < PlatformUtils.tabletWidthBreakpoint ? rail : sidebar;
  }
}

class DesktopSidebar extends StatelessWidget {
  const DesktopSidebar({
    super.key,
    required this.modules,
    required this.selectedModule,
    required this.hasServer,
    required this.onSelect,
    this.extended = true,
    this.width = 260,
    this.backgroundColor,
    this.onToggleExtended,
    this.forceOpaque = false,
  });

  final List<ClientModule> modules;
  final ClientModule selectedModule;
  final bool hasServer;
  final ValueChanged<ClientModule> onSelect;
  final bool extended;
  final double width;
  final Color? backgroundColor;
  final VoidCallback? onToggleExtended;
  final bool forceOpaque;

  @override
  Widget build(BuildContext context) {
    final selectedIndex =
        modules.indexOf(selectedModule).clamp(0, modules.length - 1);
    final scheme = Theme.of(context).colorScheme;
    final bgColor = backgroundColor ?? scheme.surface;
    // 订阅渲染模式：切换后侧栏立即在玻璃与实色之间切换。
    // 控制器尚未载入时退回策略值。
    final settings = context.watch<AppSettingsController?>();
    final glass = !forceOpaque &&
        (settings == null || !settings.loaded
            ? UIRenderPolicy.liquidGlassEnabled
            : UIRenderPolicy.glassEnabledFor(settings.uiRenderMode));

    final currentServer =
        context.watch<CurrentServerController?>()?.currentServer;
    return SafeArea(
      right: false,
      child: Container(
        width: extended ? width : null,
        decoration: BoxDecoration(
          border: Border(
            right: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.7)),
          ),
        ),
        child: Container(
          color: glass ? null : bgColor,
          child: NavigationRail(
            extended: extended,
            scrollable: true,
            backgroundColor: Colors.transparent,
            selectedIndex: selectedIndex,
            onDestinationSelected: (index) {
              Scaffold.maybeOf(context)?.closeDrawer();
              onSelect(modules[index]);
            },
            labelType: NavigationRailLabelType.none,
            useIndicator: true,
            indicatorColor: scheme.secondaryContainer,
            minExtendedWidth: width,
            leading: extended
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 12, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                context.l10n.appName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.titleLarge
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                            ),
                            if (AppReleaseChannelConfig.isPreviewFamily)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: scheme.secondaryContainer,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  ChannelWatermarkBadgeWidget.labelOf(context),
                                  style: Theme.of(context).textTheme.labelSmall
                                      ?.copyWith(
                                        color: scheme.onSecondaryContainer,
                                        fontWeight: FontWeight.w600,
                                      ),
                                ),
                              ),
                            if (onToggleExtended != null) ...[
                              const SizedBox(width: 4),
                              IconButton(
                                tooltip: context.l10n.desktopSidebarCollapse,
                                onPressed: onToggleExtended,
                                visualDensity: VisualDensity.compact,
                                iconSize: 18,
                                icon: const Icon(Icons.chevron_left_rounded),
                              ),
                            ],
                          ],
                        ),
                        if (currentServer != null) ...[
                          const SizedBox(height: AppDesignTokens.spacingSm),
                          Semantics(
                            button: true,
                            label: context.l10n.serverActionSwitch,
                            child: Material(
                              color: scheme.surfaceContainerLow,
                              borderRadius: BorderRadius.circular(
                                AppDesignTokens.radiusMd,
                              ),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(
                                  AppDesignTokens.radiusMd,
                                ),
                                onTap: () =>
                                    ServerSwitcherAction.showServerPicker(
                                      context,
                                    ),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(
                                      AppDesignTokens.radiusMd,
                                    ),
                                    border: Border.all(
                                      color: scheme.outlineVariant.withValues(
                                        alpha: 0.55,
                                      ),
                                    ),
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
                                          style: Theme.of(context)
                                              .textTheme
                                              .labelLarge
                                              ?.copyWith(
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
                        ],
                      ],
                    ),
                  )
                : (onToggleExtended != null
                      ? Padding(
                          padding: const EdgeInsets.only(top: 12, bottom: 8),
                          child: IconButton(
                            tooltip: context.l10n.desktopSidebarExpand,
                            onPressed: onToggleExtended,
                            icon: const Icon(Icons.chevron_right_rounded),
                          ),
                        )
                      : null),
            destinations: shellRailDestinations(
              context, modules, hasServer: hasServer,
            ),
          ),
        ),
      ).asGlass(
        enabled: glass,
        liquid: UIRenderPolicy.glassStyle,
        tintColor: bgColor,
      ),
    );
  }
}

