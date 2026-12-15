import 'package:flutter/material.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/layout/adaptive_layout.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/utils/error_message_utils.dart';
import 'package:onepanel_client/core/utils/snackbar_utils.dart';
import 'package:onepanel_client/core/services/apps/app_service.dart';
import 'package:onepanel_client/features/apps/providers/app_store_provider.dart';
import 'package:onepanel_client/features/apps/providers/installed_apps_provider.dart';
import 'package:onepanel_client/features/apps/widgets/app_ignored_updates_sheet.dart';
import 'package:onepanel_client/features/apps/widgets/app_store_view.dart';
import 'package:onepanel_client/features/apps/widgets/installed_apps_view.dart';
import 'package:onepanel_client/shared/shell/controllers/current_server_controller.dart';
import 'package:onepanel_client/shared/shell/widgets/no_server_selected_state.dart';
import 'package:onepanel_client/shared/shell/widgets/server_aware_page_scaffold.dart';
import 'package:provider/provider.dart';

enum _AppsSection { installed, store, updates }

class AppsPage extends StatelessWidget {
  final int initialTabIndex;

  const AppsPage({
    super.key,
    this.initialTabIndex = 0,
  });

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) =>
              InstalledAppsProvider(appService: context.read<AppService>()),
        ),
        ChangeNotifierProvider(
          create: (_) =>
              AppStoreProvider(appService: context.read<AppService>()),
        ),
      ],
      child: _AppsPageView(initialTabIndex: initialTabIndex),
    );
  }
}

class _AppsPageView extends StatefulWidget {
  const _AppsPageView({required this.initialTabIndex});

  final int initialTabIndex;

  @override
  State<_AppsPageView> createState() => _AppsPageViewState();
}

class _AppsPageViewState extends State<_AppsPageView> {
  late _AppsSection _selectedSection;
  String? _activeServerId;

  @override
  void initState() {
    super.initState();
    _selectedSection = switch (widget.initialTabIndex) {
      1 => _AppsSection.store,
      2 => _AppsSection.updates,
      _ => _AppsSection.installed,
    };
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
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final installedProvider = context.read<InstalledAppsProvider>();
      final storeProvider = context.read<AppStoreProvider>();
      await Future.wait([
        installedProvider.onServerChanged(),
        storeProvider.onServerChanged(),
      ]);
    });
  }

  Future<void> _refreshCurrent() async {
    if (_selectedSection == _AppsSection.store) {
      await context
          .read<AppStoreProvider>()
          .loadApps(refresh: true, forceRefresh: true);
    } else {
      await context
          .read<InstalledAppsProvider>()
          .loadInstalledApps(forceRefresh: true);
    }
  }

  Future<void> _syncRemote() async {
    final l10n = context.l10n;
    final storeProvider = context.read<AppStoreProvider>();
    try {
      await storeProvider.syncApps();
      if (!mounted) return;
      SnackBarUtils.showSuccess(context, l10n.appStoreSyncSuccess);
      await Future.wait([
        storeProvider.loadTags(),
        storeProvider.loadApps(refresh: true),
        context.read<InstalledAppsProvider>().loadInstalledApps(silent: true),
      ]);
    } catch (e) {
      if (mounted) {
        SnackBarUtils.showError(
          context,
          '${l10n.appStoreSyncFailed}: ${ErrorMessageUtils.userFacingMessage(e)}',
        );
      }
    }
  }

  Future<void> _syncLocal() async {
    final l10n = context.l10n;
    final storeProvider = context.read<AppStoreProvider>();
    try {
      await storeProvider.syncLocalApps();
      if (!mounted) return;
      SnackBarUtils.showSuccess(context, l10n.appStoreSyncLocalSuccess);
      await context
          .read<InstalledAppsProvider>()
          .loadInstalledApps(silent: true);
    } catch (e) {
      if (mounted) {
        SnackBarUtils.showError(
          context,
          '${l10n.appStoreSyncLocalFailed}: ${ErrorMessageUtils.userFacingMessage(e)}',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spec = AdaptiveLayoutSpec.of(context);

    return Consumer<CurrentServerController>(
      builder: (context, currentServer, _) {
        return ServerAwarePageScaffold(
          title: l10n.appsPageTitle,
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh_outlined),
              tooltip: l10n.commonRefresh,
              onPressed: currentServer.hasServer ? _refreshCurrent : null,
            ),
            PopupMenuButton<String>(
              tooltip: l10n.commonMore,
              onSelected: (value) {
                if (value == 'syncRemote') {
                  _syncRemote();
                } else if (value == 'syncLocal') {
                  _syncLocal();
                } else if (value == 'ignored') {
                  showIgnoredAppsSheet(
                    context,
                    context.read<AppStoreProvider>(),
                  );
                }
              },
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: 'syncRemote',
                  child: Row(
                    children: [
                      const Icon(Icons.cloud_sync_outlined, size: 18),
                      const SizedBox(width: AppDesignTokens.spacingSm),
                      Text(l10n.appStoreSync),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'syncLocal',
                  child: Row(
                    children: [
                      const Icon(Icons.sync_outlined, size: 18),
                      const SizedBox(width: AppDesignTokens.spacingSm),
                      Text(l10n.appStoreSyncLocal),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'ignored',
                  child: Row(
                    children: [
                      const Icon(Icons.notifications_off_outlined, size: 18),
                      const SizedBox(width: AppDesignTokens.spacingSm),
                      Text(l10n.appIgnoredUpdatesTitle),
                    ],
                  ),
                ),
              ],
            ),
          ],
          body: currentServer.hasServer
              ? Column(
                  children: [
                    AdaptiveWidthContainer(
                      maxWidth: spec.contentMaxWidth,
                      padding: EdgeInsets.fromLTRB(
                        spec.pagePadding.left,
                        AppDesignTokens.spacingMd,
                        spec.pagePadding.right,
                        AppDesignTokens.spacingSm,
                      ),
                      child: Selector<InstalledAppsProvider, int>(
                        selector: (_, provider) => provider.updatableCount,
                        builder: (context, updatableCount, _) {
                          return SizedBox(
                            width: double.infinity,
                            child: SegmentedButton<_AppsSection>(
                              showSelectedIcon: false,
                              segments: [
                                ButtonSegment<_AppsSection>(
                                  value: _AppsSection.installed,
                                  icon: const Icon(
                                    Icons.download_done_rounded,
                                    size: 18,
                                  ),
                                  label: Text(
                                    l10n.appStoreInstalled,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                ButtonSegment<_AppsSection>(
                                  value: _AppsSection.store,
                                  icon: const Icon(
                                    Icons.storefront_rounded,
                                    size: 18,
                                  ),
                                  label: Text(
                                    l10n.appStoreTitle,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                ButtonSegment<_AppsSection>(
                                  value: _AppsSection.updates,
                                  icon: Badge(
                                    isLabelVisible: updatableCount > 0,
                                    label: Text('$updatableCount'),
                                    child: const Icon(
                                      Icons.system_update_rounded,
                                      size: 18,
                                    ),
                                  ),
                                  label: Text(
                                    l10n.appStoreUpdatable,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                              selected: <_AppsSection>{_selectedSection},
                              onSelectionChanged: (selection) {
                                if (selection.isEmpty) return;
                                setState(() {
                                  _selectedSection = selection.first;
                                });
                              },
                            ),
                          );
                        },
                      ),
                    ),
                    Expanded(
                      child: IndexedStack(
                        index: _selectedSection.index,
                        children: [
                          InstalledAppsView(
                            onOpenStore: () => setState(() {
                              _selectedSection = _AppsSection.store;
                            }),
                          ),
                          const AppStoreView(),
                          InstalledAppsView(
                            updatableOnly: true,
                            onOpenStore: () => setState(() {
                              _selectedSection = _AppsSection.store;
                            }),
                          ),
                        ],
                      ),
                    ),
                  ],
                )
              : NoServerSelectedState(moduleName: l10n.appsPageTitle),
        );
      },
    );
  }
}
