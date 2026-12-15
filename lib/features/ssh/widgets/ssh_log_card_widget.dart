import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/data/models/ssh_log_models.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';

class SshLogCardWidget extends StatelessWidget {
  const SshLogCardWidget({
    super.key,
    required this.item,
    required this.onCopy,
  });

  final SshLogEntry item;
  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final timestamp = item.date == null
        ? '-'
        : DateFormat('yyyy-MM-dd HH:mm:ss').format(item.date!.toLocal());
    final isSuccess = item.status.toLowerCase() == 'success';
    final statusColor =
        isSuccess ? AppDesignTokens.success : AppDesignTokens.danger;

    return AppCard(
      leading: SectionEntryIconBadge(
        icon: isSuccess ? Icons.check_circle_outline : Icons.gpp_maybe_outlined,
        color: statusColor,
      ),
      title: '${item.address}:${item.port}',
      subtitle: Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          StatusLabelWidget(
            label: '${item.user} · ${item.authMode}',
            color: Theme.of(context).colorScheme.onSecondaryContainer,
            backgroundColor: Theme.of(context).colorScheme.secondaryContainer,
            radius: AppDesignTokens.radiusSm,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          ),
          StatusLabelWidget(
            label: item.status,
            color: statusColor,
            backgroundColor: statusColor.withValues(alpha: 0.12),
            radius: 999,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          ),
        ],
      ),
      trailing: IconButton(
        onPressed: onCopy,
        icon: const Icon(Icons.copy_all_outlined),
        tooltip: l10n.commonCopy,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LabelValueRow(
            label: l10n.sshLogsTimeLabel,
            value: timestamp,
            labelWidth: 80,
            padding: EdgeInsets.only(
              bottom: item.message.trim().isEmpty ? 0 : AppDesignTokens.spacingXs,
            ),
          ),
          if (item.message.trim().isNotEmpty)
            Text(
              item.message,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
        ],
      ),
    );
  }
}
