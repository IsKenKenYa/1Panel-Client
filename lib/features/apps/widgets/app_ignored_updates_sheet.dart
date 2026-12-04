import 'package:flutter/material.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/utils/error_message_utils.dart';
import 'package:onepanel_client/core/utils/snackbar_utils.dart';
import 'package:onepanel_client/data/models/app_models.dart';
import 'package:onepanel_client/features/apps/providers/app_store_provider.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';

/// 展示并管理已忽略更新的应用列表。
Future<void> showIgnoredAppsSheet(
  BuildContext context,
  AppStoreProvider provider,
) async {
  final l10n = context.l10n;
  List<AppInstallInfo> ignoredApps = const <AppInstallInfo>[];

  try {
    ignoredApps = await provider.loadIgnoredUpdates();
  } catch (e) {
    if (context.mounted) {
      SnackBarUtils.showError(
        context,
        '${l10n.appIgnoredUpdatesLoadFailed}: ${ErrorMessageUtils.userFacingMessage(e)}',
      );
    }
    return;
  }

  if (!context.mounted) return;
  final mutableApps = List<AppInstallInfo>.from(ignoredApps);

  await showAppFormSheet<void>(
    context,
    title: l10n.appIgnoredUpdatesTitle,
    builder: (_) => StatefulBuilder(
      builder: (sheetContext, setState) {
        if (mutableApps.isEmpty) {
          return Padding(
            padding: AppDesignTokens.pagePadding,
            child: ModuleEmptyStateWidget(
              icon: Icons.notifications_off_outlined,
              title: l10n.appIgnoredUpdatesEmpty,
            ),
          );
        }
        return ListView.separated(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
          itemCount: mutableApps.length,
          separatorBuilder: (_, _) => Divider(
            height: 1,
            color: Theme.of(sheetContext)
                .colorScheme
                .outlineVariant
                .withValues(alpha: 0.5),
          ),
          itemBuilder: (itemContext, index) {
            final app = mutableApps[index];
            return ExpressiveRow(
              leadingIcon: Icons.apps_outlined,
              title: app.appName ?? app.name ?? '-',
              subtitle: app.version ?? '-',
              trailing: TextButton(
                onPressed: () async {
                  if (app.id == null) return;
                  try {
                    await provider.cancelIgnoreUpdate(app.id!);
                    if (!sheetContext.mounted) return;
                    setState(
                      () => mutableApps.removeWhere((item) => item.id == app.id),
                    );
                  } catch (e) {
                    if (!sheetContext.mounted) return;
                    SnackBarUtils.showError(
                      sheetContext,
                      ErrorMessageUtils.userFacingMessage(e),
                    );
                  }
                },
                child: Text(l10n.appIgnoreUpdateCancel),
              ),
            );
          },
        );
      },
    ),
  );
}
