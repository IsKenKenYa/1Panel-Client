import 'package:flutter/material.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/data/models/process_models.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';

class ProcessSummaryCardWidget extends StatelessWidget {
  const ProcessSummaryCardWidget({
    super.key,
    required this.item,
    required this.statusLabel,
    required this.onOpenDetail,
    required this.onStop,
  });

  final ProcessSummary item;
  final String statusLabel;
  final VoidCallback onOpenDetail;
  final VoidCallback onStop;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final ports =
        item.listeningPorts.isEmpty ? '-' : item.listeningPorts.join(', ');
    final statusLower = item.status.toLowerCase();
    final statusColor = statusLower.contains('run')
        ? AppDesignTokens.success
        : statusLower.contains('stop') || statusLower.contains('zombie')
            ? AppDesignTokens.danger
            : scheme.onSurfaceVariant;

    return AppCard(
      onTap: onOpenDetail,
      leading: const SectionEntryIconBadge(
        icon: Icons.memory_outlined,
        color: AppDesignTokens.accentBlue,
      ),
      title: item.name,
      subtitle: Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          StatusLabelWidget(
            label: 'PID ${item.pid} · ${item.username}',
            color: scheme.onSecondaryContainer,
            backgroundColor: scheme.secondaryContainer,
            radius: AppDesignTokens.radiusSm,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          ),
          StatusLabelWidget(
            label: statusLabel,
            color: statusColor,
            backgroundColor: statusColor.withValues(alpha: 0.12),
            radius: 999,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          LabelValueRow(
            label: 'CPU / RAM',
            value: '${item.cpuPercent} · ${item.memoryText}',
            labelWidth: 92,
            padding: const EdgeInsets.only(bottom: AppDesignTokens.spacingXs),
          ),
          LabelValueRow(
            label: l10n.processesConnectionsLabel,
            value: '${item.numConnections}',
            labelWidth: 92,
            padding: const EdgeInsets.only(bottom: AppDesignTokens.spacingXs),
          ),
          LabelValueRow(
            label: l10n.processesListeningPortsLabel,
            value: ports,
            labelWidth: 92,
            padding: EdgeInsets.zero,
          ),
          const SizedBox(height: AppDesignTokens.spacingMd),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: AppDesignTokens.spacingSm,
            runSpacing: AppDesignTokens.spacingSm,
            children: <Widget>[
              FilledButton.tonalIcon(
                onPressed: onOpenDetail,
                style: FilledButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                ),
                icon: const Icon(Icons.info_outline, size: 16),
                label: Text(l10n.operationsProcessDetailTitle),
              ),
              OutlinedButton.icon(
                onPressed: onStop,
                style: OutlinedButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  foregroundColor: scheme.error,
                ),
                icon: const Icon(Icons.stop_circle_outlined, size: 16),
                label: Text(l10n.commonStop),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
