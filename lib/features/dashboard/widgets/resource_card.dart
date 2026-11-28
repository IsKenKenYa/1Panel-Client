import 'package:flutter/material.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/features/server/widgets/server_bento_metrics.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';
import '../dashboard_provider.dart';

class ResourceCard extends StatelessWidget {
  final DashboardData data;

  const ResourceCard({
    super.key,
    required this.data,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colorScheme = Theme.of(context).colorScheme;

    return AppCard(
      title: l10n.dashboardResourceTitle,
      leading: SectionEntryIconBadge(
        icon: Icons.speed_rounded,
        color: AppDesignTokens.success,
      ),
      child: Column(
        children: [
          _ResourceItem(
            icon: Icons.developer_board_outlined,
            title: l10n.dashboardCpuUsage,
            value: data.cpuPercent != null
                ? '${data.cpuPercent!.toStringAsFixed(1)}%'
                : '--',
            subtitle: data.systemInfo?.cpuCores != null &&
                    data.systemInfo!.cpuCores! > 0
                ? '${data.systemInfo!.cpuCores} ${l10n.dashboardCpuCoresLabel}'
                : null,
            percent: data.cpuPercent,
            color: AppDesignTokens.success,
          ),
          const SizedBox(height: AppDesignTokens.spacingMd),
          _ResourceItem(
            icon: Icons.memory_outlined,
            title: l10n.dashboardMemoryUsage,
            value: data.memoryPercent != null
                ? '${data.memoryPercent!.toStringAsFixed(1)}%'
                : '--',
            subtitle: data.memoryUsage,
            percent: data.memoryPercent,
            color: colorScheme.primary,
          ),
          const SizedBox(height: AppDesignTokens.spacingMd),
          _ResourceItem(
            icon: Icons.storage_outlined,
            title: l10n.dashboardDiskUsage,
            value: data.diskPercent != null
                ? '${data.diskPercent!.toStringAsFixed(1)}%'
                : '--',
            subtitle: data.diskUsage,
            percent: data.diskPercent,
            color: colorScheme.secondary,
          ),
        ],
      ),
    );
  }
}

class _ResourceItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final String? subtitle;
  final double? percent;
  final Color color;

  const _ResourceItem({
    required this.icon,
    required this.title,
    required this.value,
    this.subtitle,
    this.percent,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final statusColor = _statusColor(scheme);
    final labelColor = accessibleMetricTextColor(statusColor, scheme);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 16, color: scheme.onSurfaceVariant),
            const SizedBox(width: AppDesignTokens.spacingSm),
            Expanded(
              child: Text(
                title,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  value,
                  textAlign: TextAlign.end,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: percent == null ? scheme.onSurfaceVariant : labelColor,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                if (subtitle != null && subtitle != '--')
                  Text(
                    subtitle!,
                    textAlign: TextAlign.end,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
              ],
            ),
          ],
        ),
        if (percent != null) ...[
          const SizedBox(height: AppDesignTokens.spacingSm),
          AnimatedLinearMeter(
            percent: percent,
            color: statusColor,
            minHeight: 7,
          ),
        ],
      ],
    );
  }

  Color _statusColor(ColorScheme scheme) {
    if (percent == null) return color;
    if (percent! >= 90) return scheme.error;
    if (percent! >= 70) return AppDesignTokens.warning;
    return color;
  }
}
