import 'package:flutter/material.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/data/models/common_models.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';
import '../dashboard_provider.dart';

class ServerInfoCard extends StatelessWidget {
  final DashboardData data;

  const ServerInfoCard({
    super.key,
    required this.data,
  });

  @override
  Widget build(BuildContext context) {
    final systemInfo = data.systemInfo;
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = context.l10n;
    final loadLine = (data.load != null && data.load5 != null && data.load15 != null)
        ? '${data.load!.toStringAsFixed(2)} / ${data.load5!.toStringAsFixed(2)} / ${data.load15!.toStringAsFixed(2)}'
        : null;

    return AppCard(
      title: l10n.dashboardServerInfoTitle,
      leading: systemInfo != null
          ? OsDistroBadge.fromSystemInfo(
              os: systemInfo.os,
              platform: systemInfo.platform,
            )
          : SectionEntryIconBadge(
              icon: Icons.dns_outlined,
              color: AppDesignTokens.warning,
            ),
      subtitle: Text(
        systemInfo != null
            ? l10n.dashboardServerStatusOk
            : l10n.dashboardServerStatusConnecting,
        style: TextStyle(
          color: systemInfo != null
              ? colorScheme.primary
              : colorScheme.tertiary,
        ),
      ),
      trailing: systemInfo == null
          ? Icon(Icons.computer, color: colorScheme.tertiary)
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LabelValueRow(
            label: l10n.dashboardHostNameLabel,
            value: systemInfo?.hostname ?? '--',
          ),
          LabelValueRow(
            label: l10n.dashboardOsLabel,
            value: _formatOsInfo(systemInfo),
          ),
          LabelValueRow(
            label: l10n.dashboardUptimeLabel,
            value: _formatUptime(context, data),
          ),
          if (loadLine != null)
            LabelValueRow(
              label: l10n.serverLoadLabel,
              value: loadLine,
            ),
          if (data.lastUpdated != null) ...[
            const SizedBox(height: AppDesignTokens.spacingXs),
            Text(
              l10n.dashboardUpdatedAt(_formatTime(data.lastUpdated!)),
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _formatOsInfo(SystemInfo? info) {
    if (info == null) return '--';
    final os = info.os ?? '--';
    final platform = info.platform ?? '';
    final platformVersion = info.platformVersion ?? '';
    final kernelVersion = info.kernelVersion ?? '';

    final parts = <String>[os];
    if (platform.isNotEmpty) parts.add(platform);
    if (platformVersion.isNotEmpty) parts.add(platformVersion);

    var result = parts.join(' ');
    if (kernelVersion.isNotEmpty) {
      result += ' ($kernelVersion)';
    }
    return result;
  }

  String _formatTime(DateTime time) {
    return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}:${time.second.toString().padLeft(2, '0')}';
  }

  String _formatUptime(BuildContext context, DashboardData data) {
    final l10n = context.l10n;
    final seconds = data.uptimeSeconds;
    if (seconds != null) {
      final days = seconds ~/ 86400;
      final hours = (seconds % 86400) ~/ 3600;
      final minutes = (seconds % 3600) ~/ 60;
      if (days > 0) return l10n.dashboardUptimeDaysHours(days, hours);
      if (hours > 0) return l10n.dashboardUptimeHours(hours);
      return l10n.dashboardUptimeMinutes(minutes);
    }
    return data.uptime;
  }
}
