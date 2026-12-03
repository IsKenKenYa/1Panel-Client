import 'package:flutter/material.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/theme/app_theme.dart';
import 'package:onepanel_client/core/theme/metric_colors.dart';
import 'package:onepanel_client/core/utils/format_utils.dart';
import 'package:onepanel_client/features/server/server_models.dart';
import 'package:onepanel_client/features/server/panels/panel_presentation.dart';
import 'package:onepanel_client/features/server/widgets/panel_brand_icon.dart';
import 'package:onepanel_client/features/server/widgets/server_bento_metrics.dart';
import 'package:onepanel_client/features/server/widgets/server_metric_badges.dart';

class ServerDetailHeaderCard extends StatelessWidget {
  const ServerDetailHeaderCard({
    super.key,
    required this.server,
    required this.onRefresh,
  });

  final ServerCardViewModel server;
  final VoidCallback? onRefresh;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isZh = Localizations.localeOf(context).languageCode == 'zh';
    final metrics = server.metrics;
    final statusColor = switch (metrics.isReachable) {
      true => AppDesignTokens.success,
      false => scheme.error,
      null => scheme.outline,
    };

    return Card(
      clipBehavior: Clip.antiAlias,
      color: AppTheme.cardSurface(scheme),
      child: Padding(
        padding: AppDesignTokens.pagePadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: server.isCurrent
                            ? scheme.primaryContainer
                            : scheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(
                          AppDesignTokens.radiusMd,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: PanelBrandIcon(
                        panelType: server.config.panelType,
                        size: 24,
                        color: server.isCurrent
                            ? scheme.onPrimaryContainer
                            : scheme.onSurfaceVariant,
                      ),
                    ),
                    Positioned(
                      right: -2,
                      bottom: -2,
                      child: Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: statusColor,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppTheme.cardSurface(scheme),
                            width: 2,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: AppDesignTokens.spacingMd),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: AppDesignTokens.spacingSm,
                        runSpacing: AppDesignTokens.spacingXs,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            server.config.name,
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (server.isCurrent)
                            Chip(
                              label: Text(l10n.serverCurrent),
                              visualDensity: VisualDensity.compact,
                            ),
                          if (metrics.uptimeSeconds != null &&
                              metrics.uptimeSeconds! > 0)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: AppDesignTokens.success.withValues(
                                  alpha: 0.14,
                                ),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                formatCompactUptime(
                                  metrics.uptimeSeconds!,
                                  isZh: isZh,
                                ),
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: accessibleMetricTextColor(
                                    AppDesignTokens.success,
                                    scheme,
                                  ),
                                  fontWeight: FontWeight.w600,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${PanelPresentations.displayName(server.config.panelType)} · ${server.config.url}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppDesignTokens.spacingLg),
            ServerBentoMetrics(
              panelType: server.config.panelType,
              metrics: metrics,
            ),
            const SizedBox(height: AppDesignTokens.spacingMd),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppDesignTokens.spacingSm,
              runSpacing: AppDesignTokens.spacingSm,
              children: [
                ServerConnectionStatus(metrics: metrics),
                FilledButton.tonalIcon(
                  onPressed: onRefresh,
                  icon: const Icon(Icons.refresh_outlined),
                  label: Text(l10n.serverActionRefresh),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
