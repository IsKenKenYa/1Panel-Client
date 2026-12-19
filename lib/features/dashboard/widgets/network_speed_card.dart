import 'package:flutter/material.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/theme/metric_colors.dart';
import 'package:onepanel_client/core/utils/format_utils.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';
import '../dashboard_provider.dart';

/// 展示实时上行/下行网速折线图与累计流量摘要。
class NetworkSpeedCard extends StatelessWidget {
  const NetworkSpeedCard({super.key, required this.data});

  final DashboardData data;

  String _formatSpeed(double? bytesPerSec) {
    if (bytesPerSec == null) return '--';
    return '${formatBytes(bytesPerSec.round())}/s';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final uploadColor = AppDesignTokens.success;
    final downloadColor = scheme.primary;
    final now = data.lastUpdated ?? DateTime.now();

    final hasChartSamples =
        data.uploadSpeedHistory.length >= 2 ||
        data.downloadSpeedHistory.length >= 2;

    return AppCard(
      title: l10n.dashboardNetworkRealtimeTitle,
      leading: SectionEntryIconBadge(
        icon: Icons.show_chart_rounded,
        color: downloadColor,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: AppDesignTokens.spacingMd,
            runSpacing: AppDesignTokens.spacingSm,
            children: [
              _TrafficBadge(
                icon: Icons.arrow_downward_rounded,
                label: l10n.dashboardNetworkDownload,
                value: _formatSpeed(data.downloadSpeedBytesPerSec),
                color: downloadColor,
              ),
              _TrafficBadge(
                icon: Icons.arrow_upward_rounded,
                label: l10n.dashboardNetworkUpload,
                value: _formatSpeed(data.uploadSpeedBytesPerSec),
                color: uploadColor,
              ),
            ],
          ),
          const SizedBox(height: AppDesignTokens.spacingMd),
          if (hasChartSamples)
            RepaintBoundary(
              child: SmoothAreaChart(
                now: now,
                height: 132,
                formatTick: (val) => '${formatBytes(val.round())}/s',
                series: [
                  SmoothAreaSeries(
                    color: uploadColor,
                    points: [
                      for (final p in data.uploadSpeedHistory)
                        SmoothChartPoint(time: p.time, value: p.bytesPerSecond),
                    ],
                  ),
                  SmoothAreaSeries(
                    color: downloadColor,
                    points: [
                      for (final p in data.downloadSpeedHistory)
                        SmoothChartPoint(time: p.time, value: p.bytesPerSecond),
                    ],
                  ),
                ],
              ),
            )
          else
            Container(
              height: 76,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: scheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(AppDesignTokens.radiusMd),
              ),
              child: Text(
                l10n.dashboardAwaitingNextSample,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          if (data.netBytesRecv != null || data.netBytesSent != null) ...[
            const SizedBox(height: AppDesignTokens.spacingMd),
            Divider(
              height: 1,
              color: scheme.outlineVariant.withValues(alpha: 0.45),
            ),
            const SizedBox(height: AppDesignTokens.spacingSm),
            Wrap(
              spacing: AppDesignTokens.spacingLg,
              runSpacing: AppDesignTokens.spacingXs,
              children: [
                if (data.netBytesRecv != null)
                  _TotalTrafficText(
                    label: l10n.dashboardNetworkTotalRecv,
                    value: formatBytes(data.netBytesRecv!),
                  ),
                if (data.netBytesSent != null)
                  _TotalTrafficText(
                    label: l10n.dashboardNetworkTotalSent,
                    value: formatBytes(data.netBytesSent!),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _TrafficBadge extends StatelessWidget {
  const _TrafficBadge({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final fg = accessibleMetricTextColor(color, scheme);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppDesignTokens.radiusSm),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: fg),
          const SizedBox(width: 4),
          Text(
            '$label ',
            style: theme.textTheme.labelSmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          Text(
            value,
            style: theme.textTheme.labelMedium?.copyWith(
              color: fg,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _TotalTrafficText extends StatelessWidget {
  const _TotalTrafficText({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '$label: ',
          style: theme.textTheme.labelSmall?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
        Text(
          value,
          style: theme.textTheme.labelMedium?.copyWith(
            fontWeight: FontWeight.w600,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
