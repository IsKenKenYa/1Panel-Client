import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/data/models/script_library_models.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';

class ScriptLibraryCardWidget extends StatelessWidget {
  const ScriptLibraryCardWidget({
    super.key,
    required this.item,
    required this.interactiveLabel,
    required this.onViewCode,
    required this.onRun,
    required this.onSync,
    this.onDelete,
  });

  final ScriptLibraryInfo item;
  final String interactiveLabel;
  final VoidCallback onViewCode;
  final VoidCallback onRun;
  final VoidCallback onSync;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final createdAt = item.createdAt == null
        ? '-'
        : DateFormat('yyyy-MM-dd HH:mm').format(item.createdAt!.toLocal());
    final groups = item.groupBelong.isEmpty ? '-' : item.groupBelong.join(', ');

    return AppCard(
      onTap: onViewCode,
      leading: const SectionEntryIconBadge(
        icon: Icons.code_rounded,
        color: AppDesignTokens.accentPurple,
      ),
      title: item.name,
      subtitle: Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          StatusLabelWidget(
            label: groups,
            color: scheme.onSecondaryContainer,
            backgroundColor: scheme.secondaryContainer,
            radius: AppDesignTokens.radiusSm,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          ),
          StatusLabelWidget(
            label: '${l10n.scriptLibraryInteractiveLabel}: $interactiveLabel',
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
            case 'sync':
              onSync();
            case 'delete':
              onDelete?.call();
          }
        },
        itemBuilder: (_) => [
          PopupMenuItem(
            value: 'sync',
            child: Text(l10n.scriptLibrarySyncAction),
          ),
          if (onDelete != null)
            PopupMenuItem(
              value: 'delete',
              child: Text(
                l10n.scriptLibraryDeleteAction,
                style: TextStyle(color: scheme.error),
              ),
            ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (item.description.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: AppDesignTokens.spacingXs),
              child: Text(
                item.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
              ),
            ),
          LabelValueRow(
            label: l10n.scriptLibraryCreatedAtLabel,
            value: createdAt,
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
                onPressed: onViewCode,
                style: OutlinedButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                ),
                icon: const Icon(Icons.visibility_outlined, size: 16),
                label: Text(l10n.scriptLibraryViewCodeAction),
              ),
              FilledButton.tonalIcon(
                onPressed: onRun,
                style: FilledButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                ),
                icon: const Icon(Icons.play_arrow_rounded, size: 16),
                label: Text(l10n.scriptLibraryRunAction),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
