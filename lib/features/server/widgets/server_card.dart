import 'package:flutter/material.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/theme/app_theme.dart';
import 'package:onepanel_client/data/panels/dpanel_adapter.dart';
import 'package:onepanel_client/features/server/panels/panel_presentation.dart';
import 'package:onepanel_client/features/server/server_models.dart';
import 'package:onepanel_client/features/server/widgets/server_actions_menu.dart';
import 'package:onepanel_client/features/server/widgets/server_bento_metrics.dart';
import 'package:onepanel_client/features/server/widgets/server_metric_badges.dart';

class ServerCard extends StatelessWidget {
  const ServerCard({
    super.key,
    required this.data,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  final ServerCardViewModel data;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isZh = Localizations.localeOf(context).languageCode == 'zh';
    final panelType = data.config.panelType;
    final isDockerPanel = panelType == DPanelAdapter.panelTypeId;
    final metrics = data.metrics;
    final statusDotColor = switch (metrics.isReachable) {
      true => AppDesignTokens.success,
      false => scheme.error,
      null => scheme.outline,
    };

    return Card(
      clipBehavior: Clip.antiAlias,
      color: AppTheme.cardSurface(scheme),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDesignTokens.radiusLg),
        side: BorderSide(
          color: data.isCurrent
              ? scheme.primary.withValues(alpha: 0.65)
              : scheme.outlineVariant.withValues(alpha: 0.6),
          width: data.isCurrent ? 1.5 : 1,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: AppDesignTokens.cardPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      CircleAvatar(
                        radius: 18,
                        backgroundColor: data.isCurrent
                            ? scheme.primaryContainer
                            : scheme.surfaceContainerHighest,
                        foregroundColor: data.isCurrent
                            ? scheme.onPrimaryContainer
                            : scheme.onSurfaceVariant,
                        child: Icon(
                          isDockerPanel
                              ? Icons.view_in_ar_rounded
                              : Icons.dns_outlined,
                          size: 20,
                        ),
                      ),
                      Positioned(
                        right: -1,
                        bottom: -1,
                        child: Container(
                          width: 11,
                          height: 11,
                          decoration: BoxDecoration(
                            color: statusDotColor,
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
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                data.config.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            if (metrics.uptimeSeconds != null &&
                                metrics.uptimeSeconds! > 0) ...[
                              const SizedBox(width: 6),
                              _HeaderPill(
                                label: formatCompactUptime(
                                  metrics.uptimeSeconds!,
                                  isZh: isZh,
                                ),
                                color: AppDesignTokens.success,
                              ),
                            ] else if (metrics.isReachable == false) ...[
                              const SizedBox(width: 6),
                              _HeaderPill(
                                label: l10n.serverUnreachable,
                                color: scheme.error,
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${PanelPresentations.displayName(panelType)} · ${_extractHost(data.config.url)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  ServerActionsMenu(
                    onEdit: PanelPresentations.entries.containsKey(panelType)
                        ? onEdit
                        : null,
                    onDelete: onDelete,
                  ),
                ],
              ),
              const SizedBox(height: AppDesignTokens.spacingMd),
              ServerBentoMetrics(panelType: panelType, metrics: metrics),
              const SizedBox(height: AppDesignTokens.spacingSm),
              Wrap(
                spacing: AppDesignTokens.spacingSm,
                runSpacing: AppDesignTokens.spacingXs,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  ServerConnectionStatus(metrics: metrics),
                  if (data.isCurrent)
                    _HeaderPill(
                      label: l10n.serverCurrent,
                      color: scheme.primary,
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _extractHost(String url) {
    final uri = Uri.tryParse(url);
    return uri?.host.isNotEmpty == true ? uri!.host : url;
  }
}

class _HeaderPill extends StatelessWidget {
  const _HeaderPill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: color,
          fontWeight: FontWeight.w600,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}
