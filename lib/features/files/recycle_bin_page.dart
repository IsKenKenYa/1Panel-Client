import 'package:flutter/material.dart';
import 'package:onepanel_client/shared/widgets/module_search_field.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/layout/adaptive_layout.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/utils/format_utils.dart';
import 'package:onepanel_client/core/utils/snackbar_utils.dart';
import 'package:onepanel_client/data/models/file_models.dart';
import 'package:onepanel_client/features/files/providers/recycle_bin_provider.dart';
import 'package:onepanel_client/features/files/widgets/selection_bar.dart';
import 'package:onepanel_client/shared/shell/widgets/shell_list_bottom_padding.dart';
import 'package:onepanel_client/shared/widgets/app_card.dart';
import 'package:onepanel_client/shared/widgets/app_skeleton.dart';
import 'package:onepanel_client/shared/widgets/operations/confirm_action_sheet_widget.dart';
import 'package:onepanel_client/shared/widgets/operations/module_empty_state_widget.dart';
import 'package:onepanel_client/shared/widgets/operations/module_error_state_widget.dart';
import 'package:onepanel_client/shared/widgets/operations/partial_error_toast_listener.dart';
import 'package:onepanel_client/shared/widgets/section_card.dart';
import 'package:provider/provider.dart';

class RecycleBinPage extends StatelessWidget {
  const RecycleBinPage({super.key, this.provider});

  /// 注入已初始化的 Provider 便于测试与复用；为空时页面自行创建并加载。
  final RecycleBinProvider? provider;

  @override
  Widget build(BuildContext context) {
    final injected = provider;
    if (injected != null) {
      return ChangeNotifierProvider<RecycleBinProvider>.value(
        value: injected,
        child: const _RecycleBinView(),
      );
    }
    return ChangeNotifierProvider(
      create: (_) => RecycleBinProvider()..initialize(),
      child: const _RecycleBinView(),
    );
  }
}

class _RecycleBinView extends StatefulWidget {
  const _RecycleBinView();

  @override
  State<_RecycleBinView> createState() => _RecycleBinViewState();
}

class _RecycleBinViewState extends State<_RecycleBinView> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return Consumer<RecycleBinProvider>(
      builder: (context, provider, _) {
        return Scaffold(
          backgroundColor: Theme.of(context).colorScheme.surface,
          appBar: AppBar(
            title: Text(l10n.filesRecycleBin),
            actions: [
              IconButton(
                icon: const Icon(Icons.delete_sweep_outlined),
                onPressed: provider.files.isEmpty
                    ? null
                    : () => _confirmClearRecycleBin(context, provider),
                tooltip: l10n.recycleBinClear,
              ),
              IconButton(
                icon: const Icon(Icons.refresh_outlined),
                onPressed: provider.loadFiles,
                tooltip: l10n.systemSettingsRefresh,
              ),
            ],
          ),
          body: AdaptiveWidthContainer(
            maxWidth: AdaptiveLayoutSpec.of(context).contentMaxWidth,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: AppDesignTokens.pagePadding,
                  child: ModuleSearchField(
                    controller: _searchController,
                    labelText: l10n.recycleBinSearch,
                    suffixIcon: provider.searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            tooltip: context.l10n.commonCancel,
                            onPressed: () {
                              _searchController.clear();
                              provider.filterFiles('');
                            },
                          )
                        : null,
                    onChanged: provider.filterFiles,
                  ),
                ),
                Expanded(
                  child: _buildBody(context, provider, l10n),
                ),
              ],
            ),
          ),
          bottomNavigationBar: provider.selectedIds.isNotEmpty
              ? SelectionBar.recycleBin(
                  selectionCount: provider.selectedIds.length,
                  onRestore: () => _confirmRestoreSelected(context, provider),
                  onDeletePermanently: () => _confirmDeleteSelected(context, provider),
                  onSelectAll: provider.selectAll,
                  onDeselect: provider.clearSelection,
                )
              : null,
        );
      },
    );
  }

  Widget _buildBody(
    BuildContext context,
    RecycleBinProvider provider,
    AppLocalizations l10n,
  ) {
    final bottomPadding = shellListBottomPadding(context);

    if (provider.isLoading && provider.files.isEmpty) {
      return AppSkeletonList(
        itemCount: 4,
        linesPerCard: 2,
        padding: AppDesignTokens.pagePadding + bottomPadding,
      );
    }

    if (provider.error != null && provider.files.isEmpty) {
      return ModuleErrorStateWidget(
        message: provider.error,
        onRetry: provider.loadFiles,
      );
    }

    final Widget content;
    if (provider.filteredFiles.isEmpty) {
      content = ModuleEmptyStateWidget(
        icon: provider.searchQuery.isEmpty
            ? Icons.delete_outline
            : Icons.search_off_outlined,
        title: provider.searchQuery.isEmpty
            ? l10n.recycleBinEmpty
            : l10n.recycleBinNoResults,
      );
    } else {
      content = RefreshIndicator(
        onRefresh: provider.loadFiles,
        child: ListView.separated(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: AppDesignTokens.pagePadding + bottomPadding,
          itemCount: provider.filteredFiles.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final file = provider.filteredFiles[index];
            return _buildFileItem(context, provider, file, l10n);
          },
        ),
      );
    }

    if (provider.error == null) {
      return content;
    }
    return PartialErrorToastListener(
      errorMessage: provider.error,
      hasCachedData: provider.files.isNotEmpty,
      onRetry: provider.loadFiles,
      child: content,
    );
  }

  Widget _buildFileItem(
    BuildContext context,
    RecycleBinProvider provider,
    RecycleBinItem file,
    AppLocalizations l10n,
  ) {
    final colorScheme = Theme.of(context).colorScheme;
    final isSelected = provider.selectedIds.contains(file.rName);
    final metadata = <String>[
      file.isDir ? l10n.filesTypeDirectory : formatBytes(file.size),
    ];
    final deleteTime = _formatDateTime(file.deleteTime);
    if (deleteTime != null) {
      metadata.add(deleteTime);
    }

    return GestureDetector(
      // 桌面端右键与移动端长按等价：切换选中状态。
      onSecondaryTapDown: (_) => provider.toggleSelection(file.rName),
      onLongPress: () => provider.toggleSelection(file.rName),
      child: AppCard(
        backgroundColor: isSelected ? colorScheme.primaryContainer : null,
        leading: SectionEntryIconBadge(
          icon: file.isDir
              ? Icons.folder_outlined
              : Icons.insert_drive_file_outlined,
          color: file.isDir ? colorScheme.primary : null,
        ),
        title: file.name,
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(metadata.join(' · ')),
            Text(
              '${l10n.recycleBinSourcePath}: ${file.sourcePath}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
        trailing: PopupMenuButton<String>(
          tooltip: l10n.commonActionsMenu(file.name),
          onSelected: (value) async {
            switch (value) {
              case 'restore':
                await _confirmRestoreSingle(context, provider, file);
              case 'delete':
                await _confirmDeleteSingle(context, provider, file);
            }
          },
          itemBuilder: (context) => [
            PopupMenuItem(
              value: 'restore',
              child: Text(l10n.recycleBinRestore),
            ),
            const PopupMenuDivider(),
            PopupMenuItem(
              value: 'delete',
              child: Text(
                l10n.recycleBinDeletePermanently,
                style: TextStyle(color: colorScheme.error),
              ),
            ),
          ],
        ),
        onTap: () {
          if (provider.selectedIds.isNotEmpty) {
            provider.toggleSelection(file.rName);
          }
        },
      ),
    );
  }

  Future<void> _confirmRestoreSelected(
    BuildContext context,
    RecycleBinProvider provider,
  ) async {
    final l10n = context.l10n;
    final confirmed = await ConfirmActionSheetWidget.show(
      context,
      title: l10n.recycleBinRestore,
      message: l10n.recycleBinRestoreConfirm(provider.selectedFiles.length),
      confirmLabel: l10n.commonConfirm,
    );

    if (confirmed == true && context.mounted) {
      try {
        await provider.restoreSelected();
        if (!context.mounted) return;
        SnackBarUtils.showSuccess(context, l10n.recycleBinRestoreSuccess);
      } catch (e, stackTrace) {
        if (!context.mounted) return;
        SnackBarUtils.showErrorWithDebugDetails(context, l10n.recycleBinRestoreFailed, error: e, stackTrace: stackTrace);
      }
    }
  }

  Future<void> _confirmDeleteSelected(
    BuildContext context,
    RecycleBinProvider provider,
  ) async {
    final l10n = context.l10n;
    final confirmed = await ConfirmActionSheetWidget.show(
      context,
      title: l10n.recycleBinDeletePermanently,
      message: l10n.recycleBinDeletePermanentlyConfirm(
          provider.selectedFiles.length),
      confirmLabel: l10n.commonDelete,
      isDestructive: true,
    );

    if (confirmed == true && context.mounted) {
      try {
        await provider.deletePermanentlySelected();
        if (!context.mounted) return;
        SnackBarUtils.showSuccess(context, l10n.recycleBinDeletePermanentlySuccess);
      } catch (e, stackTrace) {
        if (!context.mounted) return;
        SnackBarUtils.showErrorWithDebugDetails(context, l10n.recycleBinDeletePermanentlyFailed, error: e, stackTrace: stackTrace);
      }
    }
  }

  Future<void> _confirmRestoreSingle(
    BuildContext context,
    RecycleBinProvider provider,
    RecycleBinItem file,
  ) async {
    final l10n = context.l10n;
    final confirmed = await ConfirmActionSheetWidget.show(
      context,
      title: l10n.recycleBinRestore,
      message: l10n.recycleBinRestoreSingleConfirm(file.name),
      confirmLabel: l10n.commonConfirm,
    );

    if (confirmed == true && context.mounted) {
      try {
        await provider.restoreSingle(file);
        if (!context.mounted) return;
        SnackBarUtils.showSuccess(context, l10n.recycleBinRestoreSuccess);
      } catch (e, stackTrace) {
        if (!context.mounted) return;
        SnackBarUtils.showErrorWithDebugDetails(context, l10n.recycleBinRestoreFailed, error: e, stackTrace: stackTrace);
      }
    }
  }

  Future<void> _confirmDeleteSingle(
    BuildContext context,
    RecycleBinProvider provider,
    RecycleBinItem file,
  ) async {
    final l10n = context.l10n;
    final confirmed = await ConfirmActionSheetWidget.show(
      context,
      title: l10n.recycleBinDeletePermanently,
      message: l10n.recycleBinDeletePermanentlySingleConfirm(file.name),
      confirmLabel: l10n.commonDelete,
      isDestructive: true,
    );

    if (confirmed == true && context.mounted) {
      try {
        await provider.deletePermanentlySingle(file);
        if (!context.mounted) return;
        SnackBarUtils.showSuccess(context, l10n.recycleBinDeletePermanentlySuccess);
      } catch (e, stackTrace) {
        if (!context.mounted) return;
        SnackBarUtils.showErrorWithDebugDetails(context, l10n.recycleBinDeletePermanentlyFailed, error: e, stackTrace: stackTrace);
      }
    }
  }

  Future<void> _confirmClearRecycleBin(
    BuildContext context,
    RecycleBinProvider provider,
  ) async {
    final l10n = context.l10n;
    final confirmed = await ConfirmActionSheetWidget.show(
      context,
      title: l10n.recycleBinClear,
      message: l10n.recycleBinClearConfirm,
      confirmLabel: l10n.commonConfirm,
      isDestructive: true,
    );

    if (confirmed == true && context.mounted) {
      try {
        await provider.clearRecycleBin();
        if (!context.mounted) return;
        SnackBarUtils.showSuccess(context, l10n.recycleBinClearSuccess);
      } catch (e, stackTrace) {
        if (!context.mounted) return;
        SnackBarUtils.showErrorWithDebugDetails(context, l10n.recycleBinClearFailed, error: e, stackTrace: stackTrace);
      }
    }
  }

  String? _formatDateTime(DateTime? time) {
    if (time == null) return null;
    final year = time.year.toString().padLeft(4, '0');
    final month = time.month.toString().padLeft(2, '0');
    final day = time.day.toString().padLeft(2, '0');
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$year-$month-$day $hour:$minute';
  }
}
