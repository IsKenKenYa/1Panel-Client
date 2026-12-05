import 'package:flutter/material.dart';
import 'package:onepanel_client/config/app_router.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/utils/error_message_utils.dart';
import 'package:onepanel_client/core/utils/snackbar_utils.dart';
import 'package:onepanel_client/data/models/app_models.dart';
import 'package:onepanel_client/features/apps/installed_app_detail_page.dart';
import 'package:onepanel_client/features/apps/providers/installed_apps_provider.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import 'app_icon.dart';

/// 已安装应用卡片
class InstalledAppCard extends StatelessWidget {
  final AppInstallInfo app;
  final VoidCallback onStart;
  final VoidCallback onStop;
  final VoidCallback onRestart;
  final VoidCallback onUninstall;
  final VoidCallback? onUpgrade;
  final VoidCallback? onMoveToTop;

  const InstalledAppCard({
    super.key,
    required this.app,
    required this.onStart,
    required this.onStop,
    required this.onRestart,
    required this.onUninstall,
    this.onUpgrade,
    this.onMoveToTop,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isRunning = app.status?.toLowerCase() == 'running';
    final statusColor =
        isRunning ? AppDesignTokens.success : colorScheme.onSurfaceVariant;
    final unknownLabel = l10n.systemSettingsUnknown;

    final ports = <String>[
      if (app.httpPort != null && app.httpPort != 0)
        '${app.httpPort} (${l10n.commonHttp})',
      if (app.httpsPort != null && app.httpsPort != 0)
        '${app.httpsPort} (${l10n.commonHttps})',
    ];
    final portsString = ports.join(', ');

    return AppCard(
      leading: AppIcon(
        appId: app.appId,
        appKey: app.appKey,
        iconUrl: app.icon,
        size: 50,
        borderRadius: AppDesignTokens.radiusMd,
      ),
      title: app.appName ?? app.name ?? unknownLabel,
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (app.name != null && app.name != app.appName)
            Text(
              app.name!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              StatusLabelWidget(
                label: app.version ?? unknownLabel,
                color: colorScheme.onSecondaryContainer,
                backgroundColor: colorScheme.secondaryContainer,
                radius: AppDesignTokens.radiusSm,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                textStyle: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              if (app.canUpdate == true)
                StatusLabelWidget(
                  label: l10n.appStoreUpdate,
                  color: AppDesignTokens.accentOrange,
                  backgroundColor:
                      AppDesignTokens.accentOrange.withValues(alpha: 0.14),
                  radius: AppDesignTokens.radiusSm,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  textStyle: theme.textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),
        ],
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          StatusLabelWidget(
            label: isRunning ? l10n.appStatusRunning : l10n.appStatusStopped,
            color: statusColor,
            backgroundColor: statusColor.withValues(alpha: 0.12),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            radius: 999,
            textStyle: theme.textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          if (onMoveToTop != null)
            PopupMenuButton<String>(
              tooltip: l10n.commonMore,
              onSelected: (value) {
                if (value == 'top') {
                  onMoveToTop?.call();
                }
              },
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: 'top',
                  child: Text(l10n.appMoveToTop),
                ),
              ],
            ),
        ],
      ),
      onTap: () {
        Navigator.pushNamed(
          context,
          AppRoutes.installedAppDetail,
          arguments: InstalledAppDetailArgs(
            appInfo: app,
            installedAppsProvider: context.read<InstalledAppsProvider?>(),
          ),
        );
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if ((app.container != null && app.container!.isNotEmpty) ||
              portsString.isNotEmpty) ...[
            Divider(
              height: 20,
              color: colorScheme.outlineVariant.withValues(alpha: 0.45),
            ),
            if (app.container != null && app.container!.isNotEmpty)
              LabelValueRow(
                label: l10n.appInstallContainerName,
                value: app.container!,
                labelWidth: 84,
                padding: const EdgeInsets.only(bottom: AppDesignTokens.spacingXs),
                valueStyle: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurface,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            if (portsString.isNotEmpty)
              LabelValueRow(
                label: l10n.appInstallPorts,
                value: portsString,
                labelWidth: 84,
                padding: EdgeInsets.zero,
                valueStyle: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurface,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
          ],
          const SizedBox(height: AppDesignTokens.spacingMd),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: AppDesignTokens.spacingSm,
            runSpacing: AppDesignTokens.spacingSm,
            children: [
              if (onUpgrade != null)
                FilledButton.icon(
                  onPressed: onUpgrade,
                  style: FilledButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                  icon: const Icon(Icons.system_update_alt_rounded, size: 16),
                  label: Text(l10n.appUpdate),
                ),
              if (app.webUI != null && app.webUI!.isNotEmpty)
                FilledButton.tonalIcon(
                  onPressed: () => _openWeb(context, app.webUI!),
                  style: FilledButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                  icon: const Icon(Icons.open_in_new_rounded, size: 16),
                  label: Text(l10n.appActionWeb),
                ),
              if (isRunning) ...[
                OutlinedButton.icon(
                  onPressed: onStop,
                  style: OutlinedButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                  icon: const Icon(Icons.stop_rounded, size: 16),
                  label: Text(l10n.appActionStop),
                ),
                FilledButton.tonalIcon(
                  onPressed: onRestart,
                  style: FilledButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                  icon: const Icon(Icons.restart_alt_rounded, size: 16),
                  label: Text(l10n.appActionRestart),
                ),
              ] else
                FilledButton.tonalIcon(
                  onPressed: onStart,
                  style: FilledButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                  icon: const Icon(Icons.play_arrow_rounded, size: 16),
                  label: Text(l10n.appActionStart),
                ),
              IconButton.outlined(
                tooltip: l10n.appActionUninstall,
                onPressed: onUninstall,
                style: IconButton.styleFrom(
                  foregroundColor: colorScheme.error,
                  side: BorderSide(
                    color: colorScheme.error.withValues(alpha: 0.45),
                  ),
                ),
                icon: const Icon(Icons.delete_outline_rounded, size: 18),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _openWeb(BuildContext context, String urlString) async {
    final l10n = context.l10n;
    final url = Uri.tryParse(urlString);
    if (url == null) return;
    try {
      if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
        if (context.mounted) {
          SnackBarUtils.showError(
            context,
            l10n.appOperateFailed(l10n.commonUnknownError),
          );
        }
      }
    } catch (e) {
      if (context.mounted) {
        SnackBarUtils.showError(
          context,
          l10n.appOperateFailed(ErrorMessageUtils.userFacingMessage(e)),
        );
      }
    }
  }
}
