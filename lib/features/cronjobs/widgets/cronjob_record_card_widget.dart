import 'package:flutter/material.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/data/models/cronjob_record_models.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';

class CronjobRecordCardWidget extends StatelessWidget {
  const CronjobRecordCardWidget({
    super.key,
    required this.item,
    required this.statusLabel,
    required this.onTap,
  });

  final CronjobRecordInfo item;
  final String statusLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final lower = item.status.toLowerCase();
    final statusColor = lower == 'success'
        ? AppDesignTokens.success
        : lower == 'failed'
            ? AppDesignTokens.danger
            : AppDesignTokens.warning;

    return AppCard(
      onTap: onTap,
      leading: SectionEntryIconBadge(
        icon: lower == 'success'
            ? Icons.check_circle_outline
            : lower == 'failed'
                ? Icons.error_outline
                : Icons.hourglass_empty_rounded,
        color: statusColor,
      ),
      title: item.startTime,
      subtitle: Wrap(
        spacing: 6,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          StatusLabelWidget(
            label: statusLabel,
            color: statusColor,
            backgroundColor: statusColor.withValues(alpha: 0.12),
            radius: 999,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          ),
          if (item.message.trim().isNotEmpty)
            Text(
              item.message,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
        ],
      ),
      trailing: StatusLabelWidget(
        label: item.interval == 0 ? '-' : '${item.interval} ms',
        color: scheme.onSecondaryContainer,
        backgroundColor: scheme.secondaryContainer,
        radius: AppDesignTokens.radiusSm,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      ),
    );
  }
}
