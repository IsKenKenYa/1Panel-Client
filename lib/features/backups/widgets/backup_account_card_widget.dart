import 'package:flutter/material.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/data/models/backup_account_models.dart';
import 'package:onepanel_client/shared/i18n/backup_l10n_helper.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';

class BackupAccountCardWidget extends StatelessWidget {
  const BackupAccountCardWidget({
    super.key,
    required this.account,
    required this.endpoint,
    required this.scopeLabel,
    this.onEdit,
    required this.onTest,
    required this.onBrowseFiles,
    this.onDelete,
    this.onRefreshToken,
  });

  final BackupAccountInfo account;
  final String endpoint;
  final String scopeLabel;
  final VoidCallback? onEdit;
  final VoidCallback onTest;
  final VoidCallback onBrowseFiles;
  final VoidCallback? onDelete;
  final VoidCallback? onRefreshToken;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final hasMenu =
        onEdit != null || onRefreshToken != null || onDelete != null;

    return AppCard(
      leading: const SectionEntryIconBadge(
        icon: Icons.cloud_upload_outlined,
        color: AppDesignTokens.accentTeal,
      ),
      title: account.name,
      subtitle: Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          StatusLabelWidget(
            label: backupProviderLabel(l10n, account.type),
            color: scheme.onSecondaryContainer,
            backgroundColor: scheme.secondaryContainer,
            radius: AppDesignTokens.radiusSm,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          ),
          StatusLabelWidget(
            label: scopeLabel,
            color: scheme.onSurfaceVariant,
            backgroundColor: scheme.surfaceContainerHigh,
            radius: AppDesignTokens.radiusSm,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          ),
        ],
      ),
      trailing: hasMenu
          ? PopupMenuButton<String>(
              tooltip: l10n.commonMore,
              onSelected: (value) {
                switch (value) {
                  case 'edit':
                    onEdit?.call();
                  case 'refresh':
                    onRefreshToken?.call();
                  case 'delete':
                    onDelete?.call();
                }
              },
              itemBuilder: (_) => [
                if (onEdit != null)
                  PopupMenuItem(value: 'edit', child: Text(l10n.commonEdit)),
                if (onRefreshToken != null)
                  PopupMenuItem(
                    value: 'refresh',
                    child: Text(l10n.backupAccountCardRefreshTokenAction),
                  ),
                if (onDelete != null)
                  PopupMenuItem(
                    value: 'delete',
                    child: Text(
                      l10n.commonDelete,
                      style: TextStyle(color: scheme.error),
                    ),
                  ),
              ],
            )
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if ((account.bucket ?? '').isNotEmpty)
            LabelValueRow(
              label: l10n.backupAccountCardBucketLabel,
              value: account.bucket!,
              labelWidth: 84,
              padding: const EdgeInsets.only(bottom: AppDesignTokens.spacingXs),
            ),
          if (endpoint.isNotEmpty)
            LabelValueRow(
              label: l10n.backupAccountCardEndpointLabel,
              value: endpoint,
              labelWidth: 84,
              padding: const EdgeInsets.only(bottom: AppDesignTokens.spacingXs),
            ),
          if ((account.backupPath ?? '').isNotEmpty)
            LabelValueRow(
              label: l10n.backupAccountCardPathLabel,
              value: account.backupPath!,
              labelWidth: 84,
              padding: EdgeInsets.zero,
            ),
          const SizedBox(height: AppDesignTokens.spacingMd),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: AppDesignTokens.spacingSm,
            runSpacing: AppDesignTokens.spacingSm,
            children: <Widget>[
              OutlinedButton.icon(
                onPressed: onTest,
                style: OutlinedButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                ),
                icon: const Icon(Icons.network_check_rounded, size: 16),
                label: Text(l10n.backupFormTestConnectionAction),
              ),
              FilledButton.tonalIcon(
                onPressed: onBrowseFiles,
                style: FilledButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                ),
                icon: const Icon(Icons.folder_open_outlined, size: 16),
                label: Text(l10n.backupAccountCardBrowseFilesAction),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
