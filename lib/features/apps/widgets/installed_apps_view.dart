import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:onepanel_client/config/app_router.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/layout/adaptive_layout.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/utils/error_message_utils.dart';
import 'package:onepanel_client/core/utils/snackbar_utils.dart';
import 'package:onepanel_client/data/models/app_models.dart';
import 'package:onepanel_client/shared/shell/shell_navigation.dart';
import 'package:onepanel_client/shared/shell/widgets/shell_list_bottom_padding.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';
import 'package:provider/provider.dart';

import '../providers/installed_apps_provider.dart';
import 'installed_app_card.dart';

enum _InstalledFilter { all, running, stopped }

class InstalledAppsView extends StatefulWidget {
  const InstalledAppsView({
    super.key,
    this.updatableOnly = false,
    this.onOpenStore,
  });

  final bool updatableOnly;
  final VoidCallback? onOpenStore;

  @override
  State<InstalledAppsView> createState() => _InstalledAppsViewState();
}

class _InstalledAppsViewState extends State<InstalledAppsView> {
  final TextEditingController _searchController = TextEditingController();
  _InstalledFilter _statusFilter = _InstalledFilter.all;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final provider = context.read<InstalledAppsProvider>();
      if (provider.installedApps.isEmpty && !provider.isLoading) {
        provider.loadInstalledApps();
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _handleRefresh() async {
    await context
        .read<InstalledAppsProvider>()
        .loadInstalledApps(forceRefresh: true);
  }

  Future<void> _handleUpgrade(AppInstallInfo app) async {
    final l10n = context.l10n;
    final provider = context.read<InstalledAppsProvider>();
    if (app.id == null) return;
    final confirmed = await ConfirmActionSheetWidget.show(
      context,
      title: l10n.appUpdateTitle,
      message: l10n.appUpdateConfirm(app.appName ?? app.name ?? '', 'latest'),
      confirmLabel: l10n.appUpdate,
      confirmIcon: Icons.system_update_alt_rounded,
    );
    if (!confirmed || !mounted) return;
    try {
      await provider.updateApp(app.id.toString());
      if (mounted) {
        SnackBarUtils.showSuccess(context, l10n.appUpdateSuccess);
      }
    } catch (e) {
      if (mounted) {
        SnackBarUtils.showError(
          context,
          l10n.appUpdateFailed(ErrorMessageUtils.userFacingMessage(e)),
        );
      }
    }
  }

  Future<void> _showUninstallDialog(AppInstallInfo app) async {
    final l10n = context.l10n;
    final provider = context.read<InstalledAppsProvider>();
    Map<String, dynamic> checkResult = const {};
    try {
      checkResult = await provider.checkUninstall(app.id.toString());
    } catch (_) {
      checkResult = const {};
    }

    final String checkText = checkResult.isEmpty
        ? ''
        : '\n\n${const JsonEncoder.withIndent('  ').convert(checkResult)}';

    if (!mounted) return;
    final confirmed = await ConfirmActionSheetWidget.show(
      context,
      title: l10n.appActionUninstall,
      message: '${l10n.appUninstallConfirm}$checkText',
      confirmLabel: l10n.appActionUninstall,
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;
    try {
      await provider.uninstallApp(app.id.toString());
      if (mounted) {
        SnackBarUtils.showSuccess(context, l10n.appOperateSuccess);
      }
    } catch (e) {
      if (mounted) {
        SnackBarUtils.showError(
          context,
          l10n.appOperateFailed(ErrorMessageUtils.userFacingMessage(e)),
        );
      }
    }
  }

  Future<void> _handleOperate(String id, String operation) async {
    final l10n = context.l10n;
    try {
      await context.read<InstalledAppsProvider>().operateApp(id, operation);
      if (mounted) {
        SnackBarUtils.showSuccess(context, l10n.appOperateSuccess);
      }
    } catch (e) {
      if (mounted) {
        SnackBarUtils.showError(
          context,
          l10n.appOperateFailed(ErrorMessageUtils.userFacingMessage(e)),
        );
      }
    }
  }

  List<AppInstallInfo> _filteredApps(InstalledAppsProvider provider) {
    final base = widget.updatableOnly
        ? provider.updatableApps
        : provider.installedApps;
    final query = _searchController.text.trim().toLowerCase();

    return base.where((app) {
      if (!widget.updatableOnly) {
        final isRunning = app.status?.toLowerCase() == 'running';
        if (_statusFilter == _InstalledFilter.running && !isRunning) {
          return false;
        }
        if (_statusFilter == _InstalledFilter.stopped && isRunning) {
          return false;
        }
      }
      if (query.isEmpty) return true;
      final fields = [
        app.appName,
        app.name,
        app.appKey,
        app.container,
        app.version,
      ];
      return fields.any(
        (field) => field != null && field.toLowerCase().contains(query),
      );
    }).toList(growable: false);
  }

  int _columnCount(double width) {
    if (width >= 1240) return 3;
    if (width >= 720) return 2;
    return 1;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spec = AdaptiveLayoutSpec.of(context);

    return Consumer<InstalledAppsProvider>(
      builder: (context, provider, child) {
        if (provider.isLoading && provider.installedApps.isEmpty) {
          return AdaptiveWidthContainer(
            maxWidth: spec.contentMaxWidth,
            child: AppSkeletonList(
              itemCount: 4,
              linesPerCard: 3,
              padding: spec.pagePadding + shellListBottomPadding(context),
            ),
          );
        }

        if (provider.error != null && provider.installedApps.isEmpty) {
          return ModuleErrorStateWidget(
            message: provider.error,
            onRetry: _handleRefresh,
          );
        }

        final sourceApps = widget.updatableOnly
            ? provider.updatableApps
            : provider.installedApps;

        if (sourceApps.isEmpty) {
          return _buildEmptyState(context, l10n);
        }

        final filtered = _filteredApps(provider);
        const gap = AppDesignTokens.spacingMd;
        final bottomPadding =
            AppDesignTokens.spacingXl + shellListBottomPadding(context).bottom;

        return PartialErrorToastListener(
          errorMessage: provider.error,
          hasCachedData: provider.installedApps.isNotEmpty,
          onRetry: _handleRefresh,
          child: Column(
            children: [
              AdaptiveWidthContainer(
                maxWidth: spec.contentMaxWidth,
                padding: EdgeInsets.fromLTRB(
                  spec.pagePadding.left,
                  AppDesignTokens.spacingXs,
                  spec.pagePadding.right,
                  AppDesignTokens.spacingSm,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ModuleSearchField(
                      controller: _searchController,
                      hintText: l10n.appStoreSearchHint,
                      onChanged: (_) => setState(() {}),
                      suffixIcon: _searchController.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: l10n.commonClear,
                              icon: const Icon(Icons.close_rounded, size: 18),
                              onPressed: () {
                                _searchController.clear();
                                setState(() {});
                              },
                            ),
                    ),
                    if (!widget.updatableOnly) ...[
                      const SizedBox(height: AppDesignTokens.spacingSm),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(
                                right: AppDesignTokens.spacingSm,
                              ),
                              child: FilterChip(
                                label: Text(
                                  '${l10n.appStoreAllCategories} (${provider.stats.total})',
                                ),
                                selected: _statusFilter == _InstalledFilter.all,
                                onSelected: (_) => setState(
                                  () => _statusFilter = _InstalledFilter.all,
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.only(
                                right: AppDesignTokens.spacingSm,
                              ),
                              child: FilterChip(
                                label: Text(
                                  '${l10n.appStatusRunning} (${provider.stats.running})',
                                ),
                                selected:
                                    _statusFilter == _InstalledFilter.running,
                                onSelected: (_) => setState(
                                  () => _statusFilter = _InstalledFilter.running,
                                ),
                              ),
                            ),
                            FilterChip(
                              label: Text(
                                '${l10n.appStatusStopped} (${provider.stats.stopped})',
                              ),
                              selected:
                                  _statusFilter == _InstalledFilter.stopped,
                              onSelected: (_) => setState(
                                () => _statusFilter = _InstalledFilter.stopped,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: _handleRefresh,
                  child: AdaptiveWidthContainer(
                    maxWidth: spec.contentMaxWidth,
                    child: filtered.isEmpty
                        ? ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(top: 48),
                                child: ModuleEmptyStateWidget(
                                  icon: Icons.search_off_rounded,
                                  title: l10n.commonEmpty,
                                  actions: [
                                    FilledButton.tonal(
                                      onPressed: () {
                                        _searchController.clear();
                                        setState(() {
                                          _statusFilter = _InstalledFilter.all;
                                        });
                                      },
                                      child: Text(l10n.commonReset),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          )
                        : LayoutBuilder(
                            builder: (context, constraints) {
                              final columns = _columnCount(constraints.maxWidth);
                              final rowCount =
                                  (filtered.length + columns - 1) ~/ columns;
                              return ListView.builder(
                                padding: EdgeInsets.fromLTRB(
                                  spec.pagePadding.left,
                                  AppDesignTokens.spacingXs,
                                  spec.pagePadding.right,
                                  bottomPadding,
                                ),
                                itemCount: rowCount,
                                itemBuilder: (context, rowIndex) {
                                  final start = rowIndex * columns;
                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: gap),
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        for (var col = 0;
                                            col < columns;
                                            col++) ...[
                                          if (col > 0)
                                            const SizedBox(width: gap),
                                          Expanded(
                                            child: start + col < filtered.length
                                                ? _buildCard(filtered[start + col])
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
        );
      },
    );
  }

  Widget _buildCard(AppInstallInfo app) {
    return InstalledAppCard(
      app: app,
      onStart: () => _handleOperate(app.id.toString(), 'start'),
      onStop: () => _handleOperate(app.id.toString(), 'stop'),
      onRestart: () => _handleOperate(app.id.toString(), 'restart'),
      onUninstall: () => _showUninstallDialog(app),
      onUpgrade: app.canUpdate == true ? () => _handleUpgrade(app) : null,
      onMoveToTop: widget.updatableOnly
          ? null
          : () => _handleMoveToTop(context, app),
    );
  }

  Future<void> _handleMoveToTop(
    BuildContext context,
    AppInstallInfo app,
  ) async {
    final id = app.id;
    if (id == null) return;
    try {
      await context.read<InstalledAppsProvider>().moveToTop(id);
      if (!context.mounted) return;
      SnackBarUtils.showSuccess(context, context.l10n.commonSaveSuccess);
    } catch (_) {
      if (!context.mounted) return;
      SnackBarUtils.showError(context, context.l10n.commonSaveFailed);
    }
  }

  Widget _buildEmptyState(BuildContext context, AppLocalizations l10n) {
    if (widget.updatableOnly) {
      return ModuleEmptyStateWidget(
        title: l10n.appStoreUpdatesEmptyTitle,
        description: l10n.appStoreUpdatesEmptyDesc,
        icon: Icons.check_circle_outline_rounded,
        actions: [
          FilledButton.tonalIcon(
            onPressed: _handleRefresh,
            icon: const Icon(Icons.refresh_outlined),
            label: Text(l10n.commonRefresh),
          ),
        ],
      );
    }

    return ModuleEmptyStateWidget(
      title: l10n.commonEmpty,
      description: l10n.appsInstalledEmptyDescription,
      icon: Icons.apps_outlined,
      actionLabel: l10n.appStoreInstall,
      onAction: widget.onOpenStore ??
          () => openRouteRespectingShell(context, AppRoutes.appStore),
      actions: [
        TextButton.icon(
          onPressed: _handleRefresh,
          icon: const Icon(Icons.refresh_outlined),
          label: Text(l10n.commonRefresh),
        ),
      ],
    );
  }
}
