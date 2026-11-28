import 'package:flutter/material.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/utils/format_utils.dart';
import 'package:onepanel_client/data/models/monitor_models.dart';
import 'package:onepanel_client/features/server/widgets/server_bento_metrics.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';

/// 展示主机挂载的磁盘分区用量详情，超出默认折叠上限时支持展开全部挂载点。
class DiskPartitionsCard extends StatefulWidget {
  const DiskPartitionsCard({super.key, required this.disks});

  final List<DiskData> disks;

  @override
  State<DiskPartitionsCard> createState() => _DiskPartitionsCardState();
}

class _DiskPartitionsCardState extends State<DiskPartitionsCard> {
  static const int _collapsedLimit = 4;
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final disks = widget.disks;
    if (disks.isEmpty) {
      return const SizedBox.shrink();
    }
    final canCollapse = disks.length > _collapsedLimit;
    final visibleDisks = (!canCollapse || _expanded)
        ? disks
        : disks.take(_collapsedLimit).toList(growable: false);
    final l10n = context.l10n;

    return AppCard(
      title: l10n.dashboardDiskPartitionsTitle,
      leading: SectionEntryIconBadge(
        icon: Icons.storage_rounded,
        color: Theme.of(context).colorScheme.secondary,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < visibleDisks.length; i++) ...[
            _DiskPartitionRow(disk: visibleDisks[i]),
            if (i < visibleDisks.length - 1) ...[
              const SizedBox(height: AppDesignTokens.spacingSm),
              Divider(
                height: 1,
                color: Theme.of(context)
                    .colorScheme
                    .outlineVariant
                    .withValues(alpha: 0.45),
              ),
              const SizedBox(height: AppDesignTokens.spacingSm),
            ],
          ],
          if (canCollapse) ...[
            const SizedBox(height: AppDesignTokens.spacingSm),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => setState(() => _expanded = !_expanded),
                icon: Icon(
                  _expanded
                      ? Icons.expand_less_rounded
                      : Icons.expand_more_rounded,
                  size: 18,
                ),
                label: Text(
                  _expanded
                      ? l10n.dashboardDiskCollapse
                      : l10n.dashboardDiskShowAll(disks.length),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _DiskPartitionRow extends StatelessWidget {
  const _DiskPartitionRow({required this.disk});

  final DiskData disk;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final percent = disk.usedPercent.clamp(0.0, 100.0).toDouble();
    final barColor = metricHealthColor(percent, scheme);
    final title = disk.path.isNotEmpty ? disk.path : disk.device;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                disk.type.isNotEmpty ? '$title (${disk.type})' : title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: AppDesignTokens.spacingSm),
            Text(
              '${percent.toStringAsFixed(1)}%',
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: accessibleMetricTextColor(barColor, scheme),
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        AnimatedLinearMeter(
          percent: percent,
          color: barColor,
          minHeight: 6,
        ),
        const SizedBox(height: 4),
        Text(
          '${formatBytes(disk.used, format: ByteSizeFormat.fixedGB)} / '
          '${formatBytes(disk.total, format: ByteSizeFormat.fixedGB)}',
          style: theme.textTheme.labelSmall?.copyWith(
            color: scheme.onSurfaceVariant,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
