import 'package:flutter/material.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/utils/format_utils.dart';
import 'package:onepanel_client/features/backups/models/backup_record_list_item.dart';
import 'package:onepanel_client/shared/i18n/backup_l10n_helper.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';

class BackupRecordCardWidget extends StatelessWidget {
  const BackupRecordCardWidget({
    super.key,
    required this.item,
    required this.onDownload,
    required this.onDelete,
    required this.onRecover,
    required this.onEditDescription,
  });

  final BackupRecordListItem item;
  final VoidCallback onDownload;
  final VoidCallback onDelete;
  final VoidCallback onRecover;
  final VoidCallback onEditDescription;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final record = item.record;
    final status = record.status.trim();
    final isSuccess = status.toLowerCase() == 'success';
    final statusColor =
        isSuccess ? AppDesignTokens.success : scheme.onSurfaceVariant;

    return AppCard(
      leading: const SectionEntryIconBadge(
        icon: Icons.inventory_2_outlined,
        color: AppDesignTokens.accentBlue,
      ),
      title: record.fileName ?? '-',
      subtitle: Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          StatusLabelWidget(
            label:
                '${backupProviderLabel(l10n, record.accountType ?? '-')} · ${record.accountName ?? '-'}',
            color: scheme.onSecondaryContainer,
            backgroundColor: scheme.secondaryContainer,
            radius: AppDesignTokens.radiusSm,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          ),
          StatusLabelWidget(
            label: status,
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
            label: l10n.backupRecordsSizeLabel,
            value: item.size == null ? '-' : formatBytes(item.size!),
            labelWidth: 80,
            padding: const EdgeInsets.only(bottom: AppDesignTokens.spacingXs),
          ),
          if ((record.fileDir ?? '').isNotEmpty)
            LabelValueRow(
              label: l10n.commonPath,
              value: record.fileDir!,
              labelWidth: 80,
              padding: const EdgeInsets.only(bottom: AppDesignTokens.spacingXs),
            ),
          if ((record.description ?? '').isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: AppDesignTokens.spacingXs),
              child: Text(
                record.description!,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
              ),
            ),
          const SizedBox(height: AppDesignTokens.spacingMd),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: AppDesignTokens.spacingSm,
            runSpacing: AppDesignTokens.spacingSm,
            children: <Widget>[
              OutlinedButton.icon(
                onPressed: onDownload,
                style: OutlinedButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                ),
                icon: const Icon(Icons.download_outlined, size: 16),
                label: Text(l10n.backupRecordsDownloadAction),
              ),
              FilledButton.tonalIcon(
                onPressed: onRecover,
                style: FilledButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                ),
                icon: const Icon(Icons.restore_rounded, size: 16),
                label: Text(l10n.backupRecordsRecoverAction),
              ),
              IconButton.outlined(
                tooltip: l10n.backupRecordsEditDescriptionAction,
                onPressed: onEditDescription,
                icon: const Icon(Icons.edit_note_rounded, size: 18),
              ),
              IconButton.outlined(
                tooltip: l10n.commonDelete,
                onPressed: onDelete,
                style: IconButton.styleFrom(
                  foregroundColor: scheme.error,
                  side: BorderSide(color: scheme.error.withValues(alpha: 0.45)),
                ),
                icon: const Icon(Icons.delete_outline_rounded, size: 18),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
