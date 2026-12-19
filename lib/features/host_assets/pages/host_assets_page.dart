import 'package:flutter/material.dart';
import 'package:onepanel_client/config/app_router.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/layout/adaptive_layout.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/shared/widgets/module_search_field.dart';
import 'package:onepanel_client/data/models/host_models.dart';
import 'package:onepanel_client/shared/group/widgets/group_selector_sheet_widget.dart';
import 'package:onepanel_client/features/host_assets/providers/host_assets_provider.dart';
import 'package:onepanel_client/features/host_assets/widgets/host_asset_card_widget.dart';
import 'package:onepanel_client/shared/mixins/server_aware_page_mixin.dart';
import 'package:onepanel_client/shared/shell/widgets/server_aware_page_scaffold.dart';
import 'package:onepanel_client/shared/widgets/operations/async_state_page_body_widget.dart';
import 'package:onepanel_client/shared/widgets/operations/confirm_action_sheet_widget.dart';
import 'package:provider/provider.dart';

typedef HostAssetsGroupPicker = Future<int?> Function({
  required BuildContext context,
  required String groupType,
  int? initialSelectedGroupId,
  bool allowClearSelection,
  String? clearOptionLabel,
});

class HostAssetsPage extends StatefulWidget {
  const HostAssetsPage({
    super.key,
    this.groupPicker,
  });

  final HostAssetsGroupPicker? groupPicker;

  @override
  State<HostAssetsPage> createState() => _HostAssetsPageState();
}

class _HostAssetsPageState extends State<HostAssetsPage>
    with ServerAwarePageMixin {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      checkServerAndLoad();
    });
  }

  @override
  void onServerReady() {
    context.read<HostAssetsProvider>().load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Consumer<HostAssetsProvider>(
      builder: (context, provider, _) {
        final selectionMode = provider.selectedIds.isNotEmpty;
        return ServerAwarePageScaffold(
          title: l10n.operationsHostAssetsTitle,
          onServerChanged: () =>
              context.read<HostAssetsProvider>().load(forceRefresh: true),
          actions: <Widget>[
            if (selectionMode)
              IconButton(
                onPressed: provider.isMutating ? null : _deleteSelected,
                icon: const Icon(Icons.delete_outline),
                tooltip: l10n.commonDelete,
              ),
            IconButton(
              onPressed: () => Navigator.pushNamed(context, AppRoutes.hostNetwork),
              icon: const Icon(Icons.lan_outlined),
              tooltip: l10n.hostNetworkTitle,
            ),
            IconButton(
              onPressed: () => _pickGroupFilter(provider),
              icon: const Icon(Icons.folder_outlined),
              tooltip: l10n.hostAssetsGroupFilterAction,
            ),
            IconButton(
              onPressed: provider.isLoading
                  ? null
                  : () => provider.load(forceRefresh: true),
              icon: const Icon(Icons.refresh_outlined),
              tooltip: l10n.commonRefresh,
            ),
          ],
          floatingActionButton: FloatingActionButton.extended(
            heroTag: 'host_assets_create_fab',
            onPressed: () => _openForm(),
            icon: const Icon(Icons.add_outlined),
            label: Text(l10n.commonCreate),
          ),
          body: AdaptiveWidthContainer(
            maxWidth: AdaptiveLayoutSpec.of(context).contentMaxWidth,
            child: Column(
              children: <Widget>[
                Padding(
                  padding: AppDesignTokens.cardPadding,
                  child: Column(
                    children: <Widget>[
                      ModuleSearchField(
                        controller: _searchController,
                        onChanged: (value) {
                          provider.updateSearchQuery(value);
                          setState(() {});
                        },
                        onSubmitted: (_) => provider.load(),
                        textInputAction: TextInputAction.search,
                        hintText: l10n.hostAssetsSearchHint,
                        suffixIcon: _searchController.text.isEmpty
                            ? null
                            : IconButton(
                                tooltip: l10n.commonClear,
                                onPressed: () {
                                  _searchController.clear();
                                  provider.updateSearchQuery('');
                                  setState(() {});
                                  provider.load();
                                },
                                icon: const Icon(Icons.close_rounded, size: 18),
                              ),
                      ),
                      const SizedBox(height: 12),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: FilterChip(
                          label: Text(
                            provider.selectedGroupId == null
                                ? l10n.hostAssetsFilterAllGroups
                                : _groupLabel(provider),
                          ),
                          selected: provider.selectedGroupId != null,
                          onSelected: (_) => _pickGroupFilter(provider),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: AsyncStatePageBodyWidget(
                    isLoading: provider.isLoading,
                    isEmpty: provider.isEmpty,
                    errorMessage: provider.errorMessage,
                    onRetry: () => provider.load(forceRefresh: true),
                    emptyTitle: l10n.hostAssetsEmptyTitle,
                    emptyDescription: l10n.hostAssetsEmptyDescription,
                    emptyActionLabel: l10n.commonCreate,
                    onEmptyAction: _openForm,
                    child: RefreshIndicator(
                      onRefresh: () => provider.load(forceRefresh: true),
                      child: ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        itemCount: provider.hosts.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final host = provider.hosts[index];
                          return GestureDetector(
                            onLongPress: () => provider.toggleSelection(host.id),
                            // 桌面端右键与移动端长按等价：切换选中状态。
                            onSecondaryTapDown:
                                (_) => provider.toggleSelection(host.id),
                            child: HostAssetCardWidget(
                              host: host,
                              groupLabel: _hostGroupLabel(host, l10n),
                              testState: provider.testStateFor(host.id),
                              isSelected: provider.selectedIds.contains(host.id),
                              selectionMode: selectionMode,
                              onTap: () {
                                if (selectionMode) {
                                  provider.toggleSelection(host.id);
                                }
                              },
                              onEdit: () => _openForm(host),
                              onTest: () => _testHost(host),
                              onDelete: () => _deleteSingle(host),
                              onMoveGroup: () => _moveGroup(host),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _groupLabel(HostAssetsProvider provider) {
    if (provider.groups.isEmpty) {
      return context.l10n.operationsGroupDefaultLabel;
    }
    final match = provider.groups.firstWhere(
      (group) => group.id == provider.selectedGroupId,
      orElse: () => provider.groups.first,
    );
    return match.name?.trim().isNotEmpty == true
        ? match.name!
        : context.l10n.operationsGroupDefaultLabel;
  }

  String _hostGroupLabel(HostInfo host, dynamic l10n) {
    final name = host.groupBelong?.trim();
    return name == null || name.isEmpty
        ? l10n.operationsGroupDefaultLabel
        : name;
  }

  Future<void> _pickGroupFilter(HostAssetsProvider provider) async {
    final picker = widget.groupPicker ?? _defaultGroupPicker;
    final groupId = await picker(
      context: context,
      groupType: 'host',
      initialSelectedGroupId: provider.selectedGroupId,
      allowClearSelection: true,
      clearOptionLabel: context.l10n.hostAssetsFilterAllGroups,
    );
    if (!mounted) return;
    provider.updateGroupFilter(groupId);
    await provider.load();
  }

  Future<void> _moveGroup(HostInfo host) async {
    final provider = context.read<HostAssetsProvider>();
    final picker = widget.groupPicker ?? _defaultGroupPicker;
    final groupId = await picker(
      context: context,
      groupType: 'host',
      initialSelectedGroupId: host.groupID,
      allowClearSelection: false,
    );
    if (groupId == null || groupId == host.groupID) {
      return;
    }
    await provider.moveHostGroup(host: host, groupId: groupId);
  }

  Future<void> _testHost(HostInfo host) async {
    await context.read<HostAssetsProvider>().testHost(host);
  }

  Future<void> _deleteSingle(HostInfo host) async {
    final provider = context.read<HostAssetsProvider>();
    final confirmed = await ConfirmActionSheetWidget.show(
      context,
      title: context.l10n.commonDelete,
      message: context.l10n.hostAssetsDeleteConfirm(host.name),
      confirmLabel: context.l10n.commonDelete,
      confirmIcon: Icons.delete_outline,
      isDestructive: true,
    );
    if (!confirmed) return;
    await provider.deleteHost(host);
  }

  Future<void> _deleteSelected() async {
    final provider = context.read<HostAssetsProvider>();
    final confirmed = await ConfirmActionSheetWidget.show(
      context,
      title: context.l10n.commonDelete,
      message: context.l10n.hostAssetsDeleteSelectedConfirm(
        provider.selectedIds.length,
      ),
      confirmLabel: context.l10n.commonDelete,
      confirmIcon: Icons.delete_outline,
      isDestructive: true,
    );
    if (!confirmed) return;
    await provider.deleteSelected();
  }

  Future<void> _openForm([HostInfo? host]) async {
    final refreshed = await Navigator.pushNamed(
      context,
      AppRoutes.hostAssetForm,
      arguments: host,
    );
    if (refreshed == true && mounted) {
      await context.read<HostAssetsProvider>().load(forceRefresh: true);
    }
  }

  Future<int?> _defaultGroupPicker({
    required BuildContext context,
    required String groupType,
    int? initialSelectedGroupId,
    bool allowClearSelection = false,
    String? clearOptionLabel,
  }) {
    return GroupSelectorSheetWidget.show(
      context,
      groupType: groupType,
      initialSelectedGroupId: initialSelectedGroupId,
      allowClearSelection: allowClearSelection,
      clearOptionLabel: clearOptionLabel,
    );
  }
}
