import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;
import 'package:onepanel_client/core/layout/adaptive_layout.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:provider/provider.dart';

import 'package:onepanel_client/config/app_router.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/utils/platform_utils.dart';
import 'package:onepanel_client/core/utils/keyboard_utils.dart';
import 'package:onepanel_client/core/utils/snackbar_utils.dart';
import 'package:onepanel_client/data/models/runtime_models.dart';
import 'package:onepanel_client/data/models/website_group_models.dart';
import 'package:onepanel_client/data/models/website_models.dart';
import 'package:onepanel_client/shared/shell/controllers/current_server_controller.dart';
import 'package:onepanel_client/shared/shell/shell_navigation.dart';
import 'package:onepanel_client/shared/shell/widgets/server_aware_page_scaffold.dart';
import 'package:onepanel_client/shared/shell/widgets/shell_list_bottom_padding.dart';

import '../providers/websites_provider.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';
import '../../../shared/state/selection_controller.dart';
import '../widgets/website_batch_https_form.dart';
import '../widgets/website_list_controls_widget.dart';
import '../widgets/website_list_helpers.dart';
import '../widgets/website_list_item_card_widget.dart';
import '../widgets/website_stats_card_widget.dart';

class WebsiteListPageBody extends StatefulWidget {
  const WebsiteListPageBody({super.key});

  @override
  State<WebsiteListPageBody> createState() => _WebsiteListPageBodyState();
}

class _WebsiteListPageBodyState extends State<WebsiteListPageBody> {
  String? _activeServerId;
  final TextEditingController _searchController = TextEditingController();
  final SelectionController<int> _selection = SelectionController<int>();
  bool _selectionMode = false;
  String? _typeFilter;
  int? _groupFilterId;
  bool _favoritesOnly = false;
  int? _lastSelectedIndex;
  List<WebsiteInfo>? _cachedSourceWebsites;
  bool? _cachedFavoritesOnly;
  List<WebsiteInfo> _cachedVisibleWebsites = const [];

  List<WebsiteInfo> _resolveVisibleWebsites(List<WebsiteInfo> websites) {
    if (identical(_cachedSourceWebsites, websites) &&
        _cachedFavoritesOnly == _favoritesOnly) {
      return _cachedVisibleWebsites;
    }
    _cachedSourceWebsites = websites;
    _cachedFavoritesOnly = _favoritesOnly;
    _cachedVisibleWebsites = _favoritesOnly
        ? websites
            .where((item) => item.favorite == true)
            .toList(growable: false)
        : websites;
    return _cachedVisibleWebsites;
  }

  @override
  void initState() {
    super.initState();
    _selection.addListener(_onSelectionChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<WebsitesProvider>().loadWebsites();
    });
  }

  void _onSelectionChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _selection.removeListener(_onSelectionChanged);
    _selection.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final serverId =
        Provider.of<CurrentServerController>(context).currentServerId;
    if (_activeServerId == null) {
      _activeServerId = serverId;
      return;
    }
    if (serverId == null || serverId == _activeServerId) {
      return;
    }
    _activeServerId = serverId;
    _searchController.clear();
    _selection.clear();
    _selectionMode = false;
    _lastSelectedIndex = null;
    _typeFilter = null;
    _groupFilterId = null;
    _favoritesOnly = false;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<WebsitesProvider>().onServerChanged();
    });
  }

  // Implements Shift+click range selection for desktop multi-select.
  void _handleSelectRange(int currentIndex, List<WebsiteInfo> websites) {
    if (_lastSelectedIndex == null) {
      final id = websites[currentIndex].id;
      if (id != null) {
        setState(() {
          _selection.select(id);
          _lastSelectedIndex = currentIndex;
        });
      }
      return;
    }

    final start = _lastSelectedIndex!;
    final end = currentIndex;

    final lower = start < end ? start : end;
    final upper = start > end ? start : end;

    setState(() {
      for (int i = lower; i <= upper; i++) {
        if (i >= 0 && i < websites.length) {
          final id = websites[i].id;
          if (id != null) {
            _selection.select(id);
          }
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ServerAwarePageScaffold(
      title: l10n.websitesPageTitle,
      actions: [
        IconButton(
          icon: const Icon(Icons.refresh_outlined),
          onPressed: () => context.read<WebsitesProvider>().refresh(),
          tooltip: l10n.commonRefresh,
        ),
        IconButton(
          icon: const Icon(Icons.description_outlined),
          onPressed: () =>
              openRouteRespectingShell(context, AppRoutes.websiteTemplates),
          tooltip: l10n.websitesTemplateTitle,
        ),
        IconButton(
          icon: const Icon(Icons.tune_outlined),
          onPressed: () =>
              openRouteRespectingShell(context, AppRoutes.openrestyCenter),
          tooltip: l10n.openrestyPageTitle,
        ),
      ],
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'website_list_create_fab',
        // 创建页 pop(true) 表示建站成功；返回后刷新列表，
        // 否则统计与列表停留在旧数据。
        onPressed: () async {
          // 保持单行：desktop_shell_stability_policy_test 以完整调用串做守卫。
          final created = await openRouteRespectingShell(context, AppRoutes.websiteCreate);
          if (created == true && context.mounted) {
            context.read<WebsitesProvider>().refresh();
          }
        },
        icon: const Icon(Icons.add_outlined),
        label: Text(l10n.commonCreate),
      ),
      body: Selector<
          WebsitesProvider,
          (
            List<WebsiteInfo>,
            WebsiteStats,
            List<WebsiteGroup>,
            bool,
            String?,
            String,
            String,
            String?,
            int?,
          )>(
        selector: (_, p) {
          final data = p.data;
          return (
            data.websites,
            data.stats,
            data.groups,
            data.isLoading && data.websites.isEmpty,
            data.error,
            data.orderBy,
            data.query,
            data.typeFilter,
            data.groupFilterId,
          );
        },
        builder: (context, slice, _) {
          final provider = context.read<WebsitesProvider>();
          final (
            websites,
            stats,
            groups,
            isInitialLoading,
            error,
            orderBy,
            query,
            typeFilter,
            groupFilterId,
          ) = slice;
          if (isInitialLoading) {
            return const AsyncStatePageBodyWidget(
              isLoading: true,
              child: SizedBox.shrink(),
            );
          }
          if (error != null && websites.isEmpty) {
            return AsyncStatePageBodyWidget(
              errorMessage: l10n.websitesLoadFailedMessage(error),
              onRetry: provider.loadWebsites,
              child: const SizedBox.shrink(),
            );
          }

          final visibleWebsites = _resolveVisibleWebsites(websites);

          return PartialErrorToastListener(
            errorMessage: error != null
                ? l10n.websitesLoadFailedMessage(error)
                : null,
            hasCachedData: websites.isNotEmpty,
            onRetry: provider.loadWebsites,
            child: RefreshIndicator(
              onRefresh: provider.refresh,
              child: AdaptiveWidthContainer(
                maxWidth: AdaptiveLayoutSpec.of(context).contentMaxWidth,
                child: ListView.separated(
                  scrollCacheExtent: const ScrollCacheExtent.pixels(600),
                  padding: AppDesignTokens.cardPadding +
                      shellListBottomPadding(context),
                  itemCount: visibleWebsites.isEmpty
                      ? 3
                      : visibleWebsites.length + 2,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                if (index == 0) {
                  return RepaintBoundary(
                    child: WebsitesStatsCard(stats: stats),
                  );
                }
                if (index == 1) {
                  return WebsitesListControls(
                    searchController: _searchController,
                    groups: groups,
                    selectedGroupId: _groupFilterId,
                    selectedType: _typeFilter,
                    selectionMode: _selectionMode,
                    selectedCount: _selection.selectedCount,
                    onSearch: () => applyWebsiteFilters(
                      context.read<WebsitesProvider>(),
                      query: _searchController.text.trim(),
                      type: _typeFilter,
                      websiteGroupId: _groupFilterId,
                    ),
                    onGroupChanged: (value) {
                      setState(() => _groupFilterId = value);
                      applyWebsiteFilters(
                        context.read<WebsitesProvider>(),
                        query: _searchController.text.trim(),
                        type: _typeFilter,
                        websiteGroupId: _groupFilterId,
                      );
                    },
                    onTypeChanged: (value) {
                      setState(() => _typeFilter = value);
                      applyWebsiteFilters(
                        context.read<WebsitesProvider>(),
                        query: _searchController.text.trim(),
                        type: _typeFilter,
                        websiteGroupId: _groupFilterId,
                      );
                    },
                    onToggleSelectionMode: () {
                      setState(() {
                        _selectionMode = !_selectionMode;
                        if (!_selectionMode) {
                          _selection.clear();
                        }
                      });
                    },
                    onBatchStart: () => _batchOperate(context, 'start'),
                    onBatchStop: () => _batchOperate(context, 'stop'),
                    onBatchRestart: () => _batchOperate(context, 'restart'),
                    onBatchDelete: () async {
                      if (!_selection.hasSelection) return;
                      await _confirmDelete(
                        context,
                        context.read<WebsitesProvider>(),
                        _selection.toList(),
                        null,
                      );
                    },
                    onBatchSetGroup: () =>
                        _selectBatchGroup(context, groups),
                    onBatchSetHttps: () => _batchSetHttps(context),
                    orderBy: orderBy,
                    onOrderByChanged: (orderBy) {
                      context.read<WebsitesProvider>().loadWebsites(
                            orderBy: orderBy,
                            order: orderBy == 'sort_order'
                                ? 'ascending'
                                : 'descending',
                            forceRefresh: true,
                          );
                    },
                    onBatchChangePhp: () => _batchChangePhp(context),
                    favoritesOnly: _favoritesOnly,
                    onFavoritesOnlyChanged: (value) {
                      setState(() => _favoritesOnly = value);
                    },
                  );
                }
                if (visibleWebsites.isEmpty) {
                  return ModuleEmptyStateWidget(
                    icon: Icons.language_outlined,
                    title: l10n.websitesEmptyTitle,
                    description: l10n.websitesEmptySubtitle,
                  );
                }
                final websiteIndex = index - 2;
                final website = visibleWebsites[websiteIndex];
                final id = website.id;
                final selected = id != null && _selection.isSelected(id);
                final isCustomSort = orderBy == 'sort_order' &&
                    query.isEmpty &&
                    typeFilter == null &&
                    groupFilterId == null &&
                    !_favoritesOnly;
                
                final isDesktop = PlatformUtils.isDesktop(context);

                Widget content = RepaintBoundary(
                  child: WebsiteListItemCard(
                  website: website,
                  selectionMode: _selectionMode,
                  selected: selected,
                  canMoveUp: isCustomSort && websiteIndex > 0,
                  canMoveDown: isCustomSort &&
                      websiteIndex < visibleWebsites.length - 1,
                  onTap: () {
                    if (isDesktop) {
                      // Desktop: Ctrl+click toggles individual items, Shift+click selects ranges.
                      if (id == null) return;
                      final isShiftPressed = KeyboardUtils.isShiftPressed();
                      final isControlPressed = KeyboardUtils.isModifierPressed();

                      setState(() {
                        if (isControlPressed) {
                          if (_selection.isSelected(id)) {
                            _selection.deselect(id);
                          } else {
                            _selection.select(id);
                          }
                          _lastSelectedIndex = index - 2;
                        } else if (isShiftPressed) {
                          _handleSelectRange(index - 2, visibleWebsites);
                        } else {
                          _selection.clear();
                          _selection.select(id);
                          _lastSelectedIndex = index - 2;
                        }
                      });
                    } else {
                      _selectionMode && id != null
                        ? setState(() {
                            if (_selection.isSelected(id)) {
                              _selection.deselect(id);
                            } else {
                              _selection.select(id);
                            }
                          })
                        : _openDetailAndRefresh(context, provider, website);
                    }
                  },
                  onSelectedChanged: (value) {
                    if (id != null) {
                      setState(() {
                        if (value) {
                          _selection.select(id);
                        } else {
                          _selection.deselect(id);
                        }
                        _lastSelectedIndex = index - 2;
                      });
                    }
                  },
                  onAction: (action) =>
                      _handleAction(context, provider, website, action),
                ),
                );

                if (isDesktop) {
                  final desktopCardContent = content;
                  content = GestureDetector(
                    onDoubleTap: () => openWebsiteDetail(context, website),
                    onSecondaryTapDown: (details) {
                      if (!selected && id != null) {
                        setState(() {
                          _selection.clear();
                          _selection.select(id);
                          _lastSelectedIndex = index - 2;
                        });
                      }
                      _showDesktopContextMenu(context, details.globalPosition, provider, website, l10n);
                    },
                    child: desktopCardContent,
                  );
                }

                return content;
              },
            ),
              ),
          ),
          );
        },
      ),
    );
  }

  void _showDesktopContextMenu(
    BuildContext context,
    Offset position,
    WebsitesProvider provider,
    WebsiteInfo website,
    AppLocalizations l10n,
  ) {
    final isRunning = website.status?.toLowerCase() == 'running';
    
    final currentContext = context;
    showMenu<WebsiteListAction>(
      context: currentContext,
      position: RelativeRect.fromLTRB(
        position.dx,
        position.dy,
        position.dx + 1,
        position.dy + 1,
      ),
      items: [
        if (!isRunning)
          PopupMenuItem(
            value: WebsiteListAction.start,
            child: Text(l10n.websitesActionStart),
          ),
        if (isRunning)
          PopupMenuItem(
            value: WebsiteListAction.stop,
            child: Text(l10n.websitesActionStop),
          ),
        if (isRunning)
          PopupMenuItem(
            value: WebsiteListAction.restart,
            child: Text(l10n.websitesActionRestart),
          ),
        PopupMenuItem(
          value: WebsiteListAction.favorite,
          child: Text(
            website.favorite == true
                ? (Localizations.localeOf(currentContext).languageCode == 'zh'
                    ? '取消置顶'
                    : 'Unpin')
                : (Localizations.localeOf(currentContext).languageCode == 'zh'
                    ? '置顶'
                    : 'Pin'),
          ),
        ),
        const PopupMenuDivider(),
        PopupMenuItem(
          value: WebsiteListAction.delete,
          child: Text(
            l10n.websitesActionDelete,
            style: TextStyle(color: Theme.of(currentContext).colorScheme.error),
          ),
        ),
      ],
    ).then((value) {
      if (value != null && currentContext.mounted) {
        _handleAction(currentContext, provider, website, value);
      }
    });
  }

  /// 打开站点详情并在返回后刷新：详情页删除成功会 pop(true)。
  Future<void> _openDetailAndRefresh(
    BuildContext context,
    WebsitesProvider provider,
    WebsiteInfo website,
  ) async {
    final changed = await openWebsiteDetail(context, website);
    if (changed == true && context.mounted) {
      provider.refresh();
    }
  }

  Future<void> _handleAction(
    BuildContext context,
    WebsitesProvider provider,
    WebsiteInfo website,
    WebsiteListAction action,
  ) async {
    final id = website.id;
    if (id == null) return;
    if (action == WebsiteListAction.delete) {
      await _confirmDelete(context, provider, [id], website.displayDomain);
      return;
    }
    if (action == WebsiteListAction.favorite) {
      await _toggleFavorite(context, provider, website);
      return;
    }
    if (action == WebsiteListAction.moveUp ||
        action == WebsiteListAction.moveDown) {
      await _moveWebsite(
        context,
        provider,
        id,
        delta: action == WebsiteListAction.moveUp ? -1 : 1,
      );
      return;
    }
    final ok = await provider.batchOperate(
      ids: [id],
      action: switch (action) {
        WebsiteListAction.start => 'start',
        WebsiteListAction.stop => 'stop',
        WebsiteListAction.restart => 'restart',
        WebsiteListAction.favorite => 'favorite',
        WebsiteListAction.moveUp => 'moveUp',
        WebsiteListAction.moveDown => 'moveDown',
        WebsiteListAction.delete => 'delete',
      },
    );
    if (!context.mounted) return;
    if (ok) {
      SnackBarUtils.showSuccess(context, context.l10n.websitesOperateSuccess);
    } else {
      SnackBarUtils.showError(context, context.l10n.websitesOperateFailed);
    }
  }

  Future<void> _toggleFavorite(
    BuildContext context,
    WebsitesProvider provider,
    WebsiteInfo website,
  ) async {
    final id = website.id;
    if (id == null) return;
    final ok = await provider.toggleFavorite(
      id: id,
      favorite: !(website.favorite == true),
    );
    if (!context.mounted) return;
    if (ok) {
      SnackBarUtils.showSuccess(context, context.l10n.websitesOperateSuccess);
    } else {
      SnackBarUtils.showError(
        context,
        provider.data.error ?? context.l10n.websitesOperateFailed,
      );
    }
  }

  Future<void> _moveWebsite(
    BuildContext context,
    WebsitesProvider provider,
    int websiteId, {
    required int delta,
  }) async {
    final ids = provider.data.websites
        .map((item) => item.id)
        .whereType<int>()
        .toList();
    final fromIndex = ids.indexOf(websiteId);
    final toIndex = fromIndex + delta;
    if (fromIndex < 0 || toIndex < 0 || toIndex >= ids.length) return;
    final moved = ids.removeAt(fromIndex);
    ids.insert(toIndex, moved);
    final ok = await provider.updateSort(ids);
    if (!context.mounted) return;
    if (ok) {
      SnackBarUtils.showSuccess(context, context.l10n.websitesOperateSuccess);
    } else {
      SnackBarUtils.showError(
        context,
        provider.data.error ?? context.l10n.websitesOperateFailed,
      );
    }
  }

  Future<void> _batchChangePhp(BuildContext context) async {
    if (!_selection.hasSelection) return;
    final provider = context.read<WebsitesProvider>();
    final isZh = Localizations.localeOf(context).languageCode == 'zh';
    List<RuntimeInfo> runtimes;
    try {
      runtimes = (await provider.listPhpRuntimes())
          .where((r) => r.id != null)
          .toList(growable: false);
    } catch (e) {
      if (!context.mounted) return;
      SnackBarUtils.showError(context, '$e');
      return;
    }
    if (!context.mounted) return;
    if (runtimes.isEmpty) {
      SnackBarUtils.showError(
        context,
        context.l10n.websitesBatchPhpNoRuntimes,
      );
      return;
    }
    final selection = await showAdaptiveFormPanel<
        ({int runtimeId, bool createIndexFile})>(
      context,
      builder: (_) => _BatchPhpFormDialog(runtimes: runtimes, isZh: isZh),
    );
    if (selection == null || !context.mounted) return;
    final results = await provider.batchChangePhpVersion(
      ids: _selection.toList(),
      runtimeId: selection.runtimeId,
      createIndexFile: selection.createIndexFile,
    );
    if (!context.mounted) return;
    if (results == null) {
      SnackBarUtils.showError(
        context,
        provider.data.error ?? context.l10n.websitesOperateFailed,
      );
      return;
    }
    setState(() => _selection.clear());
    final successCount = results.where((r) => r.status == 'success').length;
    final skippedCount = results.where((r) => r.status == 'skipped').length;
    final failedCount = results.where((r) => r.status == 'failed').length;
    final summary = isZh
        ? '成功 $successCount，跳过 $skippedCount，失败 $failedCount'
        : 'Success $successCount, skipped $skippedCount, failed $failedCount';
    if (failedCount == 0) {
      SnackBarUtils.showSuccess(context, summary);
    } else {
      SnackBarUtils.showError(context, summary);
    }
  }

  Future<void> _batchOperate(BuildContext context, String action) async {
    if (!_selection.hasSelection) return;
    final ok = await context.read<WebsitesProvider>().batchOperate(
          ids: _selection.toList(),
          action: action,
        );
    if (!context.mounted) return;
    if (ok) {
      SnackBarUtils.showSuccess(context, context.l10n.websitesOperateSuccess);
      setState(() => _selection.clear());
    } else {
      SnackBarUtils.showError(context, context.l10n.websitesOperateFailed);
    }
  }

  Future<void> _batchSetHttps(BuildContext context) async {
    if (!_selection.hasSelection) return;
    final result = await showAdaptiveFormPanel<
        ({bool enable, int? sslId, String httpConfig})>(
      context,
      builder: (_) => const WebsiteBatchHttpsForm(),
    );
    if (result == null || !context.mounted) return;
    final ok = await context.read<WebsitesProvider>().batchSetHttps(
          ids: _selection.toList(),
          sslId: result.sslId,
          enable: result.enable,
          httpConfig: result.httpConfig,
        );
    if (!context.mounted) return;
    if (ok) {
      SnackBarUtils.showSuccess(context, context.l10n.websitesOperateSuccess);
      setState(() => _selection.clear());
    } else {
      SnackBarUtils.showError(context, context.l10n.websitesOperateFailed);
    }
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WebsitesProvider provider,
    List<int> ids,
    String? domain,
  ) async {
    await runWebsiteBatchDelete(
      context,
      provider: provider,
      ids: ids,
      domain: domain,
      clearSelection: () => setState(() => _selection.clear()),
    );
  }

  Future<void> _selectBatchGroup(
    BuildContext context,
    List<WebsiteGroup> groups,
  ) async {
    if (!_selection.hasSelection || groups.isEmpty) return;
    await runWebsiteBatchSetGroup(
      context,
      provider: context.read<WebsitesProvider>(),
      ids: _selection.toList(),
      groups: groups,
      clearSelection: () => setState(() => _selection.clear()),
    );
  }
}

class _BatchPhpFormDialog extends StatefulWidget {
  const _BatchPhpFormDialog({
    required this.runtimes,
    required this.isZh,
  });

  final List<RuntimeInfo> runtimes;
  final bool isZh;

  @override
  State<_BatchPhpFormDialog> createState() => _BatchPhpFormDialogState();
}

class _BatchPhpFormDialogState extends State<_BatchPhpFormDialog> {
  late int _runtimeId;
  bool _createIndexFile = false;

  @override
  void initState() {
    super.initState();
    _runtimeId = widget.runtimes
            .map((r) => r.id)
            .whereType<int>()
            .firstOrNull ??
        0;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AppFormPanel(
      title: l10n.websitesBatchSwitchPhpTitle,
      onConfirm: () async {
        if (_runtimeId <= 0) return;
        Navigator.of(context).pop((
          runtimeId: _runtimeId,
          createIndexFile: _createIndexFile,
        ));
      },
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DropdownButtonFormField<int>(
            initialValue: _runtimeId,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: l10n.websitesBatchPhpRuntimeLabel,
            ),
            items: [
              for (final runtime in widget.runtimes)
                if (runtime.id != null)
                  DropdownMenuItem<int>(
                    value: runtime.id,
                    child: Text(
                      '${runtime.name ?? runtime.id}'
                      '${runtime.version?.isNotEmpty == true ? ' (${runtime.version})' : ''}',
                    ),
                  ),
            ],
            onChanged: (value) {
              if (value != null) setState(() => _runtimeId = value);
            },
          ),
          const SizedBox(height: AppDesignTokens.spacingSm),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(
              l10n.websitesBatchPhpCreateIndex,
            ),
            value: _createIndexFile,
            onChanged: (value) =>
                setState(() => _createIndexFile = value ?? false),
          ),
        ],
      ),
    );
  }
}
