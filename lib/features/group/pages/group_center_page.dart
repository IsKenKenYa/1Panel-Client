import 'package:flutter/material.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/layout/adaptive_layout.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/data/models/system_group_models.dart';
import 'package:onepanel_client/data/repositories/group_repository.dart';
import 'package:onepanel_client/features/group/providers/group_center_provider.dart';
import 'package:onepanel_client/features/group/widgets/group_edit_sheet_widget.dart';
import 'package:onepanel_client/features/shell/widgets/server_aware_page_scaffold.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';
import 'package:provider/provider.dart';

class GroupCenterPage extends StatefulWidget {
  const GroupCenterPage({
    super.key,
    this.provider,
  });

  final GroupCenterProvider? provider;

  @override
  State<GroupCenterPage> createState() => _GroupCenterPageState();
}

class _GroupCenterPageState extends State<GroupCenterPage> {
  late final GroupCenterProvider _provider;

  @override
  void initState() {
    super.initState();
    _provider = widget.provider ?? GroupCenterProvider();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      _provider.load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ChangeNotifierProvider<GroupCenterProvider>.value(
      value: _provider,
      child: Consumer<GroupCenterProvider>(
        builder: (context, provider, _) {
          return ServerAwarePageScaffold(
            title: l10n.operationsGroupCenterTitle,
            onServerChanged: () => provider.load(forceRefresh: true),
            actions: [
              IconButton(
                onPressed: provider.isLoading
                    ? null
                    : () => provider.load(forceRefresh: true),
                icon: const Icon(Icons.refresh_outlined),
                tooltip: l10n.commonRefresh,
              ),
            ],
            floatingActionButton: FloatingActionButton.extended(
              heroTag: 'group_center_create_fab',
              onPressed: provider.isMutating
                  ? null
                  : () => _openEditor(context, provider),
              icon: const Icon(Icons.add_outlined),
              label: Text(l10n.commonCreate),
            ),
            body: AdaptiveWidthContainer(
              maxWidth: AdaptiveLayoutSpec.of(context).contentMaxWidth,
              child: ListView(
                padding: AppDesignTokens.scrollPagePadding(context),
                children: [
                  SectionCard(
                    padding: EdgeInsets.zero,
                    child: ExpressiveHint(
                      icon: Icons.info_outline,
                      message: l10n.operationsGroupCenterDescription,
                    ),
                  ),
                  const SizedBox(height: AppDesignTokens.spacingLg),
                  SegmentedButton<GroupApiScope>(
                    segments: [
                      ButtonSegment<GroupApiScope>(
                        value: GroupApiScope.core,
                        label: Text(l10n.operationsGroupScopeCore),
                      ),
                      ButtonSegment<GroupApiScope>(
                        value: GroupApiScope.agent,
                        label: Text(l10n.operationsGroupScopeAgent),
                      ),
                    ],
                    selected: <GroupApiScope>{provider.scope},
                    onSelectionChanged: (Set<GroupApiScope> selection) {
                      provider.changeScope(selection.first);
                    },
                  ),
                  const SizedBox(height: AppDesignTokens.spacingMd),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: GroupCenterProvider.supportedTypes
                        .map((String type) {
                      return ChoiceChip(
                        label: Text(_typeLabel(context, type)),
                        selected: provider.groupType == type,
                        onSelected: (_) => provider.changeGroupType(type),
                      );
                    }).toList(growable: false),
                  ),
                  const SizedBox(height: AppDesignTokens.spacingLg),
                  if (provider.isLoading)
                    const Padding(
                      padding: EdgeInsets.only(bottom: AppDesignTokens.spacingMd),
                      child: AppSkeletonList(
                        itemCount: 3,
                        linesPerCard: 2,
                        shrinkWrap: true,
                        padding: EdgeInsets.zero,
                      ),
                    ),
                  if (provider.error != null) ...[
                    Padding(
                      padding: const EdgeInsets.only(
                        bottom: AppDesignTokens.spacingMd,
                      ),
                      child: ExpressiveHint(
                        icon: Icons.error_outline,
                        isError: true,
                        message: provider.error!,
                      ),
                    ),
                  ],
                  if (!provider.isLoading && provider.groups.isEmpty)
                    ModuleEmptyStateWidget(
                      title: l10n.operationsGroupSelectorTitle,
                      description: l10n.operationsGroupEmptyDescription,
                    )
                  else
                    for (final GroupInfo group in provider.groups) ...[
                      Padding(
                        padding: const EdgeInsets.only(
                          bottom: AppDesignTokens.spacingSm,
                        ),
                        child: AppCard(
                          leading: const SectionEntryIconBadge(
                            icon: Icons.folder_outlined,
                            color: AppDesignTokens.accentBlue,
                          ),
                          title: (group.name ?? '').trim().isEmpty
                              ? l10n.operationsGroupDefaultLabel
                              : group.name!,
                          subtitle: Text(
                            '${provider.scope.name} / ${_typeLabel(context, provider.groupType)}',
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (group.isDefault == true)
                                Padding(
                                  padding: const EdgeInsets.only(right: 8),
                                  child: StatusLabelWidget(
                                    label: l10n.operationsGroupDefaultLabel,
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSecondaryContainer,
                                    backgroundColor: Theme.of(context)
                                        .colorScheme
                                        .secondaryContainer,
                                    radius: 999,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                  ),
                                ),
                              IconButton(
                                onPressed:
                                    provider.isMutating || group.id == null
                                        ? null
                                        : () => _openEditor(
                                              context,
                                              provider,
                                              existing: group,
                                            ),
                                icon: const Icon(Icons.edit_outlined),
                                tooltip: l10n.commonEdit,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  String _typeLabel(BuildContext context, String type) {
    final l10n = context.l10n;
    return switch (type) {
      'host' => l10n.operationsHostAssetsTitle,
      'command' => l10n.operationsCommandsTitle,
      'cronjob' => l10n.operationsCronjobsTitle,
      'backup' => l10n.operationsBackupsTitle,
      'website' => l10n.websitesPageTitle,
      'ssh' => l10n.operationsSshTitle,
      _ => type,
    };
  }

  Future<void> _openEditor(
    BuildContext context,
    GroupCenterProvider provider, {
    GroupInfo? existing,
  }) async {
    await showAppFormSheet<bool>(
      context,
      title: existing == null
          ? context.l10n.operationsGroupCreateTitle
          : context.l10n.operationsGroupRenameTitle,
      builder: (_) => GroupEditSheetWidget(
        initialName: existing?.name,
        canDelete: existing?.id != null && existing?.isDefault != true,
        onSave: (String name) async {
          final success = existing?.id == null
              ? await provider.createGroup(name)
              : await provider.updateGroup(
                  id: existing!.id!,
                  name: name,
                  isDefault: existing.isDefault ?? false,
                );
          if (!success) {
            throw Exception(provider.error ?? 'group save failed');
          }
        },
        onDelete: existing?.id == null || existing?.isDefault == true
            ? null
            : () async {
                final success = await provider.deleteGroup(existing!.id!);
                if (!success) {
                  throw Exception(provider.error ?? 'group delete failed');
                }
              },
      ),
    );
  }
}
