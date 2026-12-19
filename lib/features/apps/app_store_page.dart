import 'package:flutter/material.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/utils/error_message_utils.dart';
import 'package:onepanel_client/core/utils/snackbar_utils.dart';
import 'package:onepanel_client/data/repositories/app_repository.dart';
import 'package:onepanel_client/features/apps/providers/app_store_provider.dart';
import 'package:onepanel_client/features/apps/widgets/app_ignored_updates_sheet.dart';
import 'package:onepanel_client/features/apps/widgets/app_store_view.dart';
import 'package:provider/provider.dart';

class AppStorePage extends StatelessWidget {
  const AppStorePage({super.key, this.provider});

  final AppStoreProvider? provider;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => provider ?? AppStoreProvider(),
      child: Builder(
        builder: (innerContext) {
          final l10n = innerContext.l10n;
          return Scaffold(
            backgroundColor: Theme.of(innerContext).colorScheme.surface,
            appBar: AppBar(
              title: Text(l10n.appStoreTitle),
              actions: [
                IconButton(
                  tooltip: l10n.appStoreSyncStore,
                  onPressed: () => _syncStore(innerContext),
                  icon: const Icon(Icons.sync_outlined),
                ),
                PopupMenuButton<String>(
                  tooltip: l10n.commonMore,
                  onSelected: (value) {
                    if (value == 'syncLocal') {
                      _syncLocalApps(innerContext);
                    } else if (value == 'ignored') {
                      showIgnoredAppsSheet(
                        innerContext,
                        innerContext.read<AppStoreProvider>(),
                      );
                    }
                  },
                  itemBuilder: (context) => [
                    PopupMenuItem(
                      value: 'syncLocal',
                      child: Text(l10n.appStoreSyncLocal),
                    ),
                    PopupMenuItem(
                      value: 'ignored',
                      child: Text(l10n.appIgnoredUpdatesTitle),
                    ),
                  ],
                ),
              ],
            ),
            body: const AppStoreView(),
          );
        },
      ),
    );
  }

  Future<void> _syncStore(BuildContext context) async {
    final l10n = context.l10n;
    final storeProvider = context.read<AppStoreProvider>();
    try {
      await AppRepository().syncAppStore();
      if (!context.mounted) return;
      SnackBarUtils.showSuccess(context, l10n.appStoreSyncStoreSuccess);
      await storeProvider.loadApps(refresh: true, forceRefresh: true);
    } catch (e) {
      if (context.mounted) {
        SnackBarUtils.showError(
          context,
          '${l10n.appStoreSyncStoreFailed}: ${ErrorMessageUtils.userFacingMessage(e)}',
        );
      }
    }
  }

  Future<void> _syncLocalApps(BuildContext context) async {
    final l10n = context.l10n;
    final storeProvider = context.read<AppStoreProvider>();
    try {
      await storeProvider.syncLocalApps();
      if (context.mounted) {
        SnackBarUtils.showSuccess(context, l10n.appStoreSyncLocalSuccess);
      }
    } catch (e) {
      if (context.mounted) {
        SnackBarUtils.showError(
          context,
          '${l10n.appStoreSyncLocalFailed}: ${ErrorMessageUtils.userFacingMessage(e)}',
        );
      }
    }
  }
}
