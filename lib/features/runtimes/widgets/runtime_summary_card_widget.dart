import 'package:flutter/material.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/data/models/runtime_models.dart';
import 'package:onepanel_client/features/runtimes/utils/runtime_l10n_helper.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';

class RuntimeSummaryCardWidget extends StatelessWidget {
  const RuntimeSummaryCardWidget({
    super.key,
    required this.item,
    required this.onOpenDetail,
    required this.onEdit,
    required this.onDelete,
    required this.onStart,
    required this.onStop,
    required this.onRestart,
    required this.canEdit,
    required this.canStart,
    required this.canStop,
    required this.canRestart,
  });

  final RuntimeInfo item;
  final VoidCallback onOpenDetail;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onStart;
  final VoidCallback onStop;
  final VoidCallback onRestart;
  final bool canEdit;
  final bool canStart;
  final bool canStop;
  final bool canRestart;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final statusLower = (item.status ?? '').toLowerCase();
    final isRunning = statusLower == 'running' || statusLower == 'normal';
    final statusColor = isRunning
        ? AppDesignTokens.success
        : statusLower.contains('err')
            ? AppDesignTokens.danger
            : scheme.onSurfaceVariant;

    return AppCard(
      onTap: onOpenDetail,
      leading: const SectionEntryIconBadge(
        icon: Icons.layers_outlined,
        color: AppDesignTokens.accentPurple,
      ),
      title: item.name ?? '-',
      subtitle: Wrap(
        spacing: 6,
        runSpacing: 6,
        children: <Widget>[
          StatusLabelWidget(
            label: runtimeTypeLabel(l10n, item.type ?? ''),
            color: scheme.onSecondaryContainer,
            backgroundColor: scheme.secondaryContainer,
            radius: AppDesignTokens.radiusSm,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          ),
          StatusLabelWidget(
            label: runtimeStatusLabel(l10n, item.status ?? ''),
            color: statusColor,
            backgroundColor: statusColor.withValues(alpha: 0.12),
            radius: 999,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          ),
          if ((item.resource ?? '').isNotEmpty)
            StatusLabelWidget(
              label: runtimeResourceLabel(l10n, item.resource ?? ''),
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
            case 'edit':
              onEdit();
            case 'delete':
              onDelete();
          }
        },
        itemBuilder: (_) => [
          if (canEdit) PopupMenuItem(value: 'edit', child: Text(l10n.commonEdit)),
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
          if ((item.version ?? '').isNotEmpty)
            LabelValueRow(
              label: l10n.runtimeFieldVersion,
              value: item.version!,
              labelWidth: 84,
              padding: const EdgeInsets.only(bottom: AppDesignTokens.spacingXs),
            ),
          if ((item.codeDir ?? '').isNotEmpty)
            LabelValueRow(
              label: l10n.runtimeFieldCodeDir,
              value: item.codeDir!,
              labelWidth: 84,
              padding: const EdgeInsets.only(bottom: AppDesignTokens.spacingXs),
            ),
          if ((item.port ?? '').isNotEmpty)
            LabelValueRow(
              label: l10n.runtimeFieldExternalPort,
              value: item.port!,
              labelWidth: 84,
              padding: const EdgeInsets.only(bottom: AppDesignTokens.spacingXs),
            ),
          if ((item.remark ?? '').isNotEmpty)
            LabelValueRow(
              label: l10n.runtimeFieldRemark,
              value: item.remark!,
              labelWidth: 84,
              padding: EdgeInsets.zero,
            ),
          const SizedBox(height: AppDesignTokens.spacingMd),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: AppDesignTokens.spacingSm,
            runSpacing: AppDesignTokens.spacingSm,
            children: <Widget>[
              if (canStart)
                FilledButton.tonalIcon(
                  onPressed: onStart,
                  style: FilledButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                  icon: const Icon(Icons.play_arrow_rounded, size: 16),
                  label: Text(l10n.runtimeActionStart),
                ),
              if (canStop)
                OutlinedButton.icon(
                  onPressed: onStop,
                  style: OutlinedButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                  icon: const Icon(Icons.stop_rounded, size: 16),
                  label: Text(l10n.runtimeActionStop),
                ),
              if (canRestart)
                FilledButton.tonalIcon(
                  onPressed: onRestart,
                  style: FilledButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                  icon: const Icon(Icons.restart_alt_rounded, size: 16),
                  label: Text(l10n.runtimeActionRestart),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
