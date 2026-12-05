import 'package:flutter/material.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/data/models/cronjob_list_models.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';

class CronjobCardWidget extends StatelessWidget {
  const CronjobCardWidget({
    super.key,
    required this.item,
    required this.statusLabel,
    required this.typeLabel,
    required this.toggleStatusLabel,
    required this.onToggleStatus,
    required this.onHandleOnce,
    required this.onOpenRecords,
    required this.onEdit,
    required this.onDelete,
    required this.onMoveGroup,
    this.onStop,
  });

  final CronjobSummary item;
  final String statusLabel;
  final String typeLabel;
  final String toggleStatusLabel;
  final VoidCallback onToggleStatus;
  final VoidCallback onHandleOnce;
  final VoidCallback onOpenRecords;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onMoveGroup;
  final VoidCallback? onStop;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final isEnabled = item.status == 'Enable';
    final statusColor = isEnabled
        ? AppDesignTokens.success
        : item.status == 'Pending'
            ? AppDesignTokens.warning
            : scheme.onSurfaceVariant;

    return AppCard(
      leading: const SectionEntryIconBadge(
        icon: Icons.schedule_rounded,
        color: AppDesignTokens.accentIndigo,
      ),
      title: item.name,
      subtitle: Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          StatusLabelWidget(
            label: typeLabel,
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
          if (item.groupBelong.isNotEmpty)
            StatusLabelWidget(
              label: item.groupBelong,
              color: scheme.onSurfaceVariant,
              backgroundColor: scheme.surfaceContainerHigh,
              radius: AppDesignTokens.radiusSm,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            ),
        ],
      ),
      trailing: PopupMenuButton<String>(
        tooltip: l10n.commonMore,
        onSelected: (value) {
          switch (value) {
            case 'toggle':
              onToggleStatus();
            case 'edit':
              onEdit();
            case 'stop':
              onStop?.call();
            case 'move':
              onMoveGroup();
            case 'delete':
              onDelete();
          }
        },
        itemBuilder: (_) => [
          PopupMenuItem(value: 'toggle', child: Text(toggleStatusLabel)),
          PopupMenuItem(value: 'edit', child: Text(l10n.commonEdit)),
          PopupMenuItem(
            value: 'move',
            child: Text(l10n.cronjobsMoveGroup),
          ),
          if (onStop != null)
            PopupMenuItem(value: 'stop', child: Text(l10n.cronjobsStopAction)),
          PopupMenuItem(
            value: 'delete',
            child: Text(
              l10n.commonDelete,
              style: TextStyle(color: scheme.error),
            ),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (item.spec.isNotEmpty)
            LabelValueRow(
              label: l10n.cronjobsSpecLabel,
              value: item.spec,
              labelWidth: 88,
              padding: const EdgeInsets.only(bottom: AppDesignTokens.spacingXs),
            ),
          if ((item.nextHandlePreview ?? '').isNotEmpty)
            LabelValueRow(
              label: l10n.cronjobsNextRunLabel,
              value: item.nextHandlePreview!,
              labelWidth: 88,
              padding: const EdgeInsets.only(bottom: AppDesignTokens.spacingXs),
            ),
          if (item.lastRecordTime.isNotEmpty)
            LabelValueRow(
              label: l10n.cronjobsLastRecordLabel,
              value: item.lastRecordTime,
              labelWidth: 88,
              padding: EdgeInsets.zero,
            ),
          const SizedBox(height: AppDesignTokens.spacingMd),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: AppDesignTokens.spacingSm,
            runSpacing: AppDesignTokens.spacingSm,
            children: <Widget>[
              OutlinedButton.icon(
                onPressed: onOpenRecords,
                style: OutlinedButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                ),
                icon: const Icon(Icons.history_rounded, size: 16),
                label: Text(l10n.cronjobsRecordsAction),
              ),
              FilledButton.tonalIcon(
                onPressed: onHandleOnce,
                style: FilledButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                ),
                icon: const Icon(Icons.play_arrow_rounded, size: 16),
                label: Text(l10n.cronjobsHandleOnceAction),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
