import 'package:flutter/material.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/data/models/website_group_models.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';

class WebsitesListControls extends StatelessWidget {
  const WebsitesListControls({
    super.key,
    required this.searchController,
    required this.groups,
    required this.selectedGroupId,
    required this.selectedType,
    required this.selectionMode,
    required this.selectedCount,
    required this.onSearch,
    required this.onGroupChanged,
    required this.onTypeChanged,
    required this.onToggleSelectionMode,
    required this.onBatchStart,
    required this.onBatchStop,
    required this.onBatchRestart,
    required this.onBatchDelete,
    required this.onBatchSetGroup,
    required this.onBatchSetHttps,
  });

  final TextEditingController searchController;
  final List<WebsiteGroup> groups;
  final int? selectedGroupId;
  final String? selectedType;
  final bool selectionMode;
  final int selectedCount;
  final VoidCallback onSearch;
  final ValueChanged<int?> onGroupChanged;
  final ValueChanged<String?> onTypeChanged;
  final VoidCallback onToggleSelectionMode;
  final Future<void> Function() onBatchStart;
  final Future<void> Function() onBatchStop;
  final Future<void> Function() onBatchRestart;
  final Future<void> Function() onBatchDelete;
  final Future<void> Function() onBatchSetGroup;
  final Future<void> Function() onBatchSetHttps;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SectionCard(
      padding: AppDesignTokens.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ModuleSearchField(
            controller: searchController,
            textInputAction: TextInputAction.search,
            hintText: l10n.commonSearch,
            onSubmitted: (_) => onSearch(),
            suffixIcon: IconButton(
              tooltip: l10n.commonSearch,
              onPressed: onSearch,
              icon: const Icon(Icons.arrow_forward_rounded, size: 18),
            ),
          ),
          const SizedBox(height: AppDesignTokens.spacingMd),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<int>(
                  initialValue: selectedGroupId,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: l10n.websitesGroupLabel),
                  items: [
                    DropdownMenuItem<int>(
                      value: null,
                      child: Text(l10n.websitesFilterAllGroups),
                    ),
                    for (final group in groups)
                      DropdownMenuItem<int>(
                        value: group.id,
                        child: Text(group.name ?? '${group.id}'),
                      ),
                  ],
                  onChanged: onGroupChanged,
                ),
              ),
              const SizedBox(width: AppDesignTokens.spacingMd),
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: selectedType,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: l10n.websitesLifecycleTypeLabel,
                  ),
                  items: [
                    DropdownMenuItem<String>(
                      value: null,
                      child: Text(l10n.websitesFilterAllTypes),
                    ),
                    DropdownMenuItem<String>(
                      value: 'runtime',
                      child: Text(l10n.websitesLifecycleTypeRuntime),
                    ),
                    DropdownMenuItem<String>(
                      value: 'proxy',
                      child: Text(l10n.websitesLifecycleTypeProxy),
                    ),
                    DropdownMenuItem<String>(
                      value: 'subsite',
                      child: Text(l10n.websitesLifecycleTypeSubsite),
                    ),
                    DropdownMenuItem<String>(
                      value: 'static',
                      child: Text(l10n.websitesLifecycleTypeStatic),
                    ),
                  ],
                  onChanged: onTypeChanged,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppDesignTokens.spacingMd),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppDesignTokens.spacingSm,
            runSpacing: AppDesignTokens.spacingSm,
            children: [
              if (selectionMode)
                Text(
                  l10n.websitesSelectedCount(selectedCount),
                  style: Theme.of(context).textTheme.titleSmall,
                )
              else
                const SizedBox.shrink(),
              OutlinedButton.icon(
                onPressed: onToggleSelectionMode,
                icon: Icon(selectionMode ? Icons.close : Icons.checklist),
                label: Text(
                  selectionMode
                      ? l10n.websitesSelectionDisable
                      : l10n.websitesSelectionEnable,
                ),
              ),
            ],
          ),
          if (selectionMode) ...[
            const SizedBox(height: AppDesignTokens.spacingSm),
            Wrap(
              spacing: AppDesignTokens.spacingXs,
              runSpacing: AppDesignTokens.spacingXs,
              children: [
                TextButton(
                  onPressed: onBatchStart,
                  child: Text(l10n.websitesActionStart),
                ),
                TextButton(
                  onPressed: onBatchStop,
                  child: Text(l10n.websitesActionStop),
                ),
                TextButton(
                  onPressed: onBatchRestart,
                  child: Text(l10n.websitesActionRestart),
                ),
                TextButton(
                  onPressed: onBatchSetGroup,
                  child: Text(l10n.websitesSetGroupAction),
                ),
                TextButton(
                  onPressed: onBatchSetHttps,
                  child: Text(l10n.websitesSetHttpsAction),
                ),
                TextButton(
                  onPressed: onBatchDelete,
                  child: Text(
                    l10n.commonDelete,
                    style: TextStyle(color: Theme.of(context).colorScheme.error),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
