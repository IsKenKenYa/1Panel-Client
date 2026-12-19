import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:onepanel_client/core/layout/adaptive_layout.dart';
import 'package:onepanel_client/core/network/api_client_manager.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/utils/error_message_utils.dart';
import 'package:onepanel_client/shared/shell/widgets/shell_list_bottom_padding.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';
import 'package:onepanel_client/config/app_router.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/utils/snackbar_utils.dart';
import 'package:onepanel_client/data/models/cronjob_form_response_models.dart';
import 'package:onepanel_client/data/models/cronjob_list_models.dart';
import 'package:onepanel_client/data/models/cronjob_form_args.dart';
import 'package:onepanel_client/features/cronjobs/models/cronjob_records_args.dart';
import 'package:onepanel_client/features/cronjobs/providers/cronjobs_provider.dart';
import 'package:onepanel_client/features/cronjobs/widgets/cronjob_card_widget.dart';
import 'package:onepanel_client/shared/group/widgets/group_selector_sheet_widget.dart';
import 'package:onepanel_client/shared/mixins/server_aware_page_mixin.dart';
import 'package:onepanel_client/shared/shell/widgets/server_aware_page_scaffold.dart';
import 'package:provider/provider.dart';

class CronjobsPage extends StatefulWidget {
  const CronjobsPage({super.key});

  @override
  State<CronjobsPage> createState() => _CronjobsPageState();
}

class _CronjobsPageState extends State<CronjobsPage>
    with ServerAwarePageMixin {
  late final TextEditingController _searchController;
  List<String> _importWarnings = const <String>[];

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
    context.read<CronjobsProvider>().load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Consumer<CronjobsProvider>(
      builder: (context, provider, _) {
        return ServerAwarePageScaffold(
          title: l10n.operationsCronjobsTitle,
          onServerChanged: () =>
              context.read<CronjobsProvider>().load(forceRefresh: true),
          actions: <Widget>[
            IconButton(
              onPressed: () => _openImportDialog(provider),
              icon: const Icon(Icons.upload_file_outlined),
              tooltip: l10n.cronjobsImportAction,
            ),
            IconButton(
              onPressed: () => _pickGroupFilter(provider),
              icon: const Icon(Icons.folder_outlined),
              tooltip: l10n.cronjobsGroupFilterAction,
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
            heroTag: 'cronjobs_create_fab',
            onPressed: _openCreate,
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
                        onChanged: provider.updateSearchQuery,
                        onSubmitted: (_) => provider.load(),
                        hintText: l10n.cronjobsSearchHint,
                      ),
                      const SizedBox(height: 12),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: FilterChip(
                          label: Text(
                            provider.selectedGroupId == null
                                ? l10n.cronjobsFilterAllGroups
                                : _groupName(provider),
                          ),
                          selected: provider.selectedGroupId != null,
                          onSelected: (_) => _pickGroupFilter(provider),
                        ),
                      ),
                      if (_importWarnings.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 12),
                        _buildImportWarningsBanner(context),
                      ],
                    ],
                  ),
                ),
                Expanded(
                  child: AsyncStatePageBodyWidget(
                    isLoading: provider.isLoading,
                    isEmpty: provider.isEmpty,
                    errorMessage: provider.errorMessage,
                    onRetry: () => provider.load(forceRefresh: true),
                    emptyTitle: l10n.cronjobsEmptyTitle,
                    emptyDescription: l10n.cronjobsEmptyDescription,
                    child: RefreshIndicator(
                      onRefresh: () => provider.load(forceRefresh: true),
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final columns = constraints.maxWidth >= 820 ? 2 : 1;
                          final rowCount =
                              (provider.items.length + columns - 1) ~/ columns;
                          const gap = AppDesignTokens.spacingMd;
                          final bottomPad = shellListBottomPadding(context);

                          Widget buildCard(CronjobSummary item) =>
                              CronjobCardWidget(
                                item: item,
                                statusLabel: _statusLabel(context, item.status),
                                typeLabel: _typeLabel(context, item.type),
                                toggleStatusLabel:
                                    _toggleStatusLabel(context, item.status),
                                onToggleStatus: () => _toggleStatus(item),
                                onHandleOnce: () => _handleOnce(item),
                                onOpenRecords: () => Navigator.pushNamed(
                                  context,
                                  AppRoutes.cronjobRecords,
                                  arguments: CronjobRecordsArgs(
                                    cronjobId: item.id,
                                    name: item.name,
                                    status: item.status,
                                  ),
                                ),
                                onEdit: () => _openEdit(item),
                                onDelete: () => _delete(item),
                                onMoveGroup: () => _moveGroup(item),
                                onStop: item.status == 'Pending'
                                    ? () => _stop(item)
                                    : null,
                              );

                          return ListView.builder(
                            padding: EdgeInsets.fromLTRB(
                              16,
                              0,
                              16,
                              16 + bottomPad.bottom,
                            ),
                            itemCount: rowCount,
                            itemBuilder: (context, rowIndex) {
                              final start = rowIndex * columns;
                              if (columns == 1) {
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: gap),
                                  child: buildCard(provider.items[start]),
                                );
                              }
                              return Padding(
                                padding: const EdgeInsets.only(bottom: gap),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    for (var col = 0; col < columns; col++) ...[
                                      if (col > 0) const SizedBox(width: gap),
                                      Expanded(
                                        child: start + col <
                                                provider.items.length
                                            ? buildCard(
                                                provider.items[start + col],
                                              )
                                            : const SizedBox.shrink(),
                                      ),
                                    ],
                                  ],
                                ),
                              );
                            },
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

  String _groupName(CronjobsProvider provider) {
    if (provider.groups.isEmpty) {
      return context.l10n.cronjobsFilterAllGroups;
    }
    final match = provider.groups.firstWhere(
      (group) => group.id == provider.selectedGroupId,
      orElse: () => provider.groups.first,
    );
    final name = match.name?.trim();
    return name == null || name.isEmpty
        ? context.l10n.operationsGroupDefaultLabel
        : name;
  }

  String _statusLabel(BuildContext context, String status) {
    switch (status) {
      case 'Enable':
        return context.l10n.cronjobsStatusEnable;
      case 'Disable':
        return context.l10n.cronjobsStatusDisable;
      case 'Pending':
        return context.l10n.cronjobsStatusPending;
      default:
        return status;
    }
  }

  String _toggleStatusLabel(BuildContext context, String status) {
    return status == 'Enable'
        ? context.l10n.cronjobsDisableAction
        : context.l10n.cronjobsEnableAction;
  }

  String _typeLabel(BuildContext context, String type) {
    switch (type) {
      case 'shell':
        return context.l10n.cronjobsTypeShell;
      case 'website':
        return context.l10n.cronjobsTypeWebsite;
      case 'database':
        return context.l10n.cronjobsTypeDatabase;
      case 'directory':
        return context.l10n.cronjobsTypeDirectory;
      case 'snapshot':
        return context.l10n.cronjobsTypeSnapshot;
      case 'clean':
        return context.l10n.cronjobsTypeLog;
      default:
        return type;
    }
  }

  Future<void> _pickGroupFilter(CronjobsProvider provider) async {
    final groupId = await GroupSelectorSheetWidget.show(
      context,
      groupType: 'cronjob',
      initialSelectedGroupId: provider.selectedGroupId,
      allowClearSelection: true,
      clearOptionLabel: context.l10n.cronjobsFilterAllGroups,
    );
    if (!mounted) return;
    provider.updateGroupFilter(groupId);
    await provider.load();
  }

  Future<void> _moveGroup(CronjobSummary item) async {
    final provider = context.read<CronjobsProvider>();
    final groupId = await GroupSelectorSheetWidget.show(
      context,
      groupType: 'cronjob',
      initialSelectedGroupId: item.groupId,
    );
    if (groupId == null || !mounted) return;
    final ok = await provider.updateGroup(item, groupId);
    if (!mounted) return;
    if (ok) {
      SnackBarUtils.showSuccess(context, context.l10n.commonSaveSuccess);
    } else {
      SnackBarUtils.showError(context, context.l10n.commonSaveFailed);
    }
  }

  Future<void> _toggleStatus(CronjobSummary item) async {
    final nextStatus = item.status == 'Enable' ? 'Disable' : 'Enable';
    final confirmed = await ConfirmActionSheetWidget.show(
      context,
      title: context.l10n.operationsCronjobsTitle,
      message: context.l10n.cronjobsUpdateStatusConfirm(
        item.name,
        _statusLabel(context, nextStatus),
      ),
      confirmLabel: context.l10n.commonConfirm,
    );
    if (!confirmed || !mounted) return;
    await context.read<CronjobsProvider>().updateStatus(item, nextStatus);
  }

  Future<void> _handleOnce(CronjobSummary item) async {
    final confirmed = await ConfirmActionSheetWidget.show(
      context,
      title: context.l10n.cronjobsHandleOnceAction,
      message: context.l10n.cronjobsHandleOnceConfirm(item.name),
      confirmLabel: context.l10n.commonConfirm,
    );
    if (!confirmed || !mounted) return;
    await context.read<CronjobsProvider>().handleOnce(item);
  }

  Future<void> _stop(CronjobSummary item) async {
    final confirmed = await ConfirmActionSheetWidget.show(
      context,
      title: context.l10n.commonStop,
      message: context.l10n.cronjobsStopConfirm(item.name),
      confirmLabel: context.l10n.commonStop,
      confirmIcon: Icons.stop_circle_outlined,
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;
    await context.read<CronjobsProvider>().stop(item);
  }

  Future<void> _delete(CronjobSummary item) async {
    final confirmed = await ConfirmActionSheetWidget.show(
      context,
      title: context.l10n.commonDelete,
      message: context.l10n.cronjobsDeleteConfirm(item.name),
      confirmLabel: context.l10n.commonDelete,
      confirmIcon: Icons.delete_outline,
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;
    await context.read<CronjobsProvider>().delete(item);
  }

  Future<void> _openEdit(CronjobSummary item) async {
    await Navigator.pushNamed(
      context,
      AppRoutes.cronjobForm,
      arguments: CronjobFormArgs(cronjobId: item.id),
    );
    if (!mounted) return;
    await context.read<CronjobsProvider>().load(forceRefresh: true);
  }

  Future<void> _openCreate() async {
    await Navigator.pushNamed(
      context,
      AppRoutes.cronjobForm,
      arguments: const CronjobFormArgs(),
    );
    if (!mounted) return;
    await context.read<CronjobsProvider>().load(forceRefresh: true);
  }

  Widget _buildImportWarningsBanner(BuildContext context) {
    final l10n = context.l10n;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppDesignTokens.warning.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppDesignTokens.radiusMd),
        border: Border.all(
          color: AppDesignTokens.warning.withValues(alpha: 0.45),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppDesignTokens.spacingSm),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Icon(
              Icons.warning_amber_rounded,
              color: AppDesignTokens.warning,
              size: 20,
            ),
            const SizedBox(width: AppDesignTokens.spacingSm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    l10n.cronjobImportWarningsTitle,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 4),
                  for (final warning in _importWarnings)
                    Text(
                      '• $warning',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                ],
              ),
            ),
            IconButton(
              tooltip: l10n.commonClose,
              onPressed: () =>
                  setState(() => _importWarnings = const <String>[]),
              icon: const Icon(Icons.close_rounded, size: 18),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openImportDialog(CronjobsProvider provider) async {
    final l10n = context.l10n;
    final jsonController = TextEditingController();
    try {
      final rawJson = await showAdaptiveFormPanel<String>(
        context,
        builder: (dialogContext) => AppFormPanel(
          title: l10n.cronjobsImportAction,
          confirmLabel: l10n.commonConfirm,
          onConfirm: () async {
            final text = jsonController.text.trim();
            if (text.isEmpty) {
              SnackBarUtils.showInfo(
                dialogContext,
                l10n.cronjobsImportInvalidJson,
              );
              return;
            }
            Navigator.of(dialogContext).pop(text);
          },
          content: TextField(
            controller: jsonController,
            minLines: 4,
            maxLines: 8,
            autocorrect: false,
            enableSuggestions: false,
            decoration: InputDecoration(
              labelText: l10n.cronjobsImportJsonLabel,
            ),
          ),
        ),
      );
      if (rawJson == null || !mounted) return;
      final dynamic decoded = jsonDecode(rawJson);
      final List<dynamic> list = decoded is List
          ? decoded
          : (decoded is Map && decoded['cronjobs'] is List
              ? decoded['cronjobs'] as List<dynamic>
              : throw const FormatException('invalid cronjobs json'));
      final items = list
          .whereType<Map>()
          .map(
            (entry) => CronjobTransItem.fromJson(
              Map<String, dynamic>.from(entry),
            ),
          )
          .toList(growable: false);
      if (items.isEmpty) {
        if (!mounted) return;
        SnackBarUtils.showError(context, l10n.cronjobsImportInvalidJson);
        return;
      }
      final api = await ApiClientManager.instance.getCronjobApi();
      final response = await api.importCronjobs(
        CronjobImportRequest(cronjobs: items),
      );
      if (!mounted) return;
      final warnings = response.data?.warnings ?? const <String>[];
      setState(() => _importWarnings = warnings);
      if (warnings.isEmpty) {
        SnackBarUtils.showSuccess(context, l10n.cronjobsImportSuccess);
      } else {
        SnackBarUtils.showInfo(context, l10n.cronjobImportWarningsTitle);
      }
      await provider.load(forceRefresh: true);
    } on FormatException {
      if (mounted) {
        SnackBarUtils.showError(context, l10n.cronjobsImportInvalidJson);
      }
    } catch (e) {
      if (mounted) {
        SnackBarUtils.showError(context, ErrorMessageUtils.userFacingMessage(e));
      }
    } finally {
      jsonController.dispose();
    }
  }
}
