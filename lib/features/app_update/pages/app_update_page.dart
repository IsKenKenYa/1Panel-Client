import 'package:flutter/material.dart';
import 'package:onepanel_client/core/config/release_channel_config.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/platform/platform_capabilities.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/utils/snackbar_utils.dart';
import 'package:onepanel_client/data/models/app_update_models.dart';
import 'package:onepanel_client/features/app_update/providers/app_update_controller.dart';
import 'package:onepanel_client/features/settings/widgets/settings_scaffold.dart';
import 'package:onepanel_client/shared/widgets/section_card.dart';
import 'package:onepanel_client/shared/widgets/text_preview_sheet.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

class AppUpdatePage extends StatelessWidget {
  const AppUpdatePage({super.key});

  static final Uri _releasesUri = Uri.parse(
    'https://github.com/IsKenKenYa/1Panel-Client/releases',
  );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final controller = context.watch<AppUpdateController>();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final status = controller.status;
    final release = controller.release;
    final channelLabel = switch (AppReleaseChannelConfig.current) {
      AppReleaseChannel.preview => l10n.releaseChannelPreview,
      AppReleaseChannel.alpha => l10n.releaseChannelAlpha,
      AppReleaseChannel.beta => l10n.releaseChannelBeta,
      AppReleaseChannel.preRelease => l10n.releaseChannelPreRelease,
      AppReleaseChannel.release => l10n.releaseChannelRelease,
    };
    final canCheck = status != AppUpdateStatus.checking &&
        status != AppUpdateStatus.downloading;
    final canDownload = status == AppUpdateStatus.updateAvailable &&
        controller.supportsInAppInstall &&
        controller.asset != null &&
        controller.asset!.sha256 != null;

    return SettingsScaffold(
      title: l10n.appUpdateTitle,
      body: ListView(
        padding: AppDesignTokens.scrollPagePadding(context),
        children: [
          SectionPropertyList(
            title: l10n.appUpdateCurrentVersion,
            properties: [
              SectionProperty(
                label: l10n.appUpdateVersionLabel,
                value:
                    '${controller.currentVersion} (${controller.currentBuildNumber})',
              ),
              SectionProperty(
                label: l10n.appUpdateChannel,
                value: channelLabel,
              ),
              SectionProperty(
                label: l10n.appUpdatePlatform,
                value: _platformLabel(PlatformCapabilities.current()),
              ),
              if (controller.deviceAbi != null)
                SectionProperty(
                  label: l10n.appUpdateAbi,
                  value: controller.deviceAbi!,
                ),
            ],
          ),
          const SizedBox(height: AppDesignTokens.spacingLg),
          SectionCard(
            title: l10n.appUpdateStatusTitle,
            padding: AppDesignTokens.cardPadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SectionEntryIconBadge(
                      icon: _statusIcon(status),
                      color: _statusColor(scheme, status),
                    ),
                    const SizedBox(width: AppDesignTokens.spacingMd),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _statusText(l10n, controller),
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (status != AppUpdateStatus.checking &&
                              controller.lastCheckAt != null) ...[
                            const SizedBox(height: 2),
                            Text(
                              '${l10n.appUpdateLastChecked} '
                              '${_formatDateTime(controller.lastCheckAt!)}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                          if (_releaseMeta(
                                l10n,
                                status,
                                release,
                                controller.asset,
                              ) case final meta?) ...[
                            const SizedBox(height: 2),
                            Text(
                              meta,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
                if (status == AppUpdateStatus.checking) ...[
                  const SizedBox(height: AppDesignTokens.spacingLg),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: const LinearProgressIndicator(minHeight: 6),
                  ),
                ],
                if (status == AppUpdateStatus.downloading) ...[
                  const SizedBox(height: AppDesignTokens.spacingLg),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: controller.downloadProgress,
                      minHeight: 6,
                    ),
                  ),
                ],
                if (status == AppUpdateStatus.error) ...[
                  const SizedBox(height: AppDesignTokens.spacingSm),
                  Text(
                    _errorText(l10n, controller.errorKind),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.error,
                    ),
                  ),
                ],
                if (status != AppUpdateStatus.checking) ...[
                  const SizedBox(height: AppDesignTokens.spacingLg),
                  Wrap(
                    spacing: AppDesignTokens.spacingSm,
                    runSpacing: AppDesignTokens.spacingSm,
                    children: [
                      if (status == AppUpdateStatus.downloading)
                        OutlinedButton.icon(
                          onPressed: controller.cancelDownload,
                          icon: const Icon(Icons.close_rounded),
                          label: Text(l10n.appUpdateCancel),
                        )
                      else if (status == AppUpdateStatus.updateAvailable) ...[
                        if (canDownload)
                          FilledButton.icon(
                            onPressed: () => _download(context),
                            icon: const Icon(Icons.download_rounded),
                            label: Text(l10n.appUpdateDownload),
                          )
                        else
                          FilledButton.tonalIcon(
                            onPressed: () => _openReleases(context),
                            icon: const Icon(Icons.open_in_new_rounded),
                            label: Text(l10n.appUpdateOpenReleases),
                          ),
                      ] else if (status == AppUpdateStatus.ready)
                        FilledButton.icon(
                          onPressed: () => _install(context),
                          icon: const Icon(Icons.install_mobile_rounded),
                          label: Text(l10n.appUpdateInstall),
                        )
                      else if (status == AppUpdateStatus.installerHandoff)
                        FilledButton.tonalIcon(
                          onPressed: () => _openReleases(context),
                          icon: const Icon(Icons.open_in_new_rounded),
                          label: Text(l10n.appUpdateOpenReleases),
                        )
                      else
                        FilledButton.tonalIcon(
                          onPressed: canCheck ? () => _check(context) : null,
                          icon: const Icon(Icons.refresh_rounded),
                          label: Text(l10n.appUpdateCheck),
                        ),
                      if (status == AppUpdateStatus.error)
                        OutlinedButton.icon(
                          onPressed: () => _openReleases(context),
                          icon: const Icon(Icons.open_in_new_rounded),
                          label: Text(l10n.appUpdateOpenReleases),
                        ),
                      if (release != null && release.body.trim().isNotEmpty)
                        TextButton.icon(
                          onPressed: () => _showNotes(context, release),
                          icon: const Icon(Icons.article_outlined),
                          label: Text(l10n.appUpdateNotesAction),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppDesignTokens.spacingLg),
          SectionCard(
            title: l10n.appUpdateSettingsTitle,
            description: controller.supportsInAppInstall
                ? null
                : l10n.appUpdateUnsupported,
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                SwitchListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: AppDesignTokens.spacingLg,
                  ),
                  secondary: const Icon(Icons.autorenew_rounded),
                  title: Text(l10n.appUpdateAutoCheck),
                  subtitle: Text(l10n.appUpdateAutoCheckDesc),
                  value: controller.autoCheckEnabled,
                  onChanged: (value) => controller.setAutoCheckEnabled(value),
                ),
                if (controller.supportsInAppInstall) ...[
                  Divider(
                    height: 1,
                    thickness: 1,
                    indent: AppDesignTokens.spacingLg,
                    endIndent: AppDesignTokens.spacingLg,
                    color: scheme.outlineVariant.withValues(alpha: 0.5),
                  ),
                  SwitchListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: AppDesignTokens.spacingLg,
                    ),
                    secondary: const Icon(Icons.wifi_rounded),
                    title: Text(l10n.appUpdateWifiOnly),
                    subtitle: Text(l10n.appUpdateWifiOnlyDesc),
                    value: controller.wifiOnly,
                    onChanged: (value) => controller.setWifiOnly(value),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _check(BuildContext context) async {
    final controller = context.read<AppUpdateController>();
    final l10n = context.l10n;
    await controller.check();
    if (!context.mounted || controller.errorKind == null) {
      return;
    }
    SnackBarUtils.showError(context, _errorText(l10n, controller.errorKind));
  }

  Future<void> _download(BuildContext context) async {
    final controller = context.read<AppUpdateController>();
    final l10n = context.l10n;
    await controller.download();
    if (!context.mounted || controller.errorKind == null) {
      return;
    }
    SnackBarUtils.showError(context, _errorText(l10n, controller.errorKind));
  }

  Future<void> _install(BuildContext context) async {
    final controller = context.read<AppUpdateController>();
    final l10n = context.l10n;
    await controller.install();
    if (!context.mounted) {
      return;
    }
    if (controller.errorKind != null) {
      SnackBarUtils.showError(context, _errorText(l10n, controller.errorKind));
      return;
    }
    SnackBarUtils.showSuccess(context, l10n.appUpdateInstallerOpened);
  }

  Future<void> _openReleases(BuildContext context) async {
    final l10n = context.l10n;
    final launched = await launchUrl(
      _releasesUri,
      mode: LaunchMode.externalApplication,
    );
    if (!launched && context.mounted) {
      SnackBarUtils.showError(context, l10n.aboutLinkOpenFailed);
    }
  }

  void _showNotes(BuildContext context, AppRelease release) {
    final l10n = context.l10n;
    final notes = _sanitizeNotes(release.body);
    TextPreviewSheet.show(
      context,
      title: l10n.appUpdateNotesTitle,
      content: notes.isEmpty ? l10n.appUpdateNotesEmpty : notes,
    );
  }

  String? _releaseMeta(
    AppLocalizations l10n,
    AppUpdateStatus status,
    AppRelease? release,
    AppReleaseAsset? asset,
  ) {
    if (release == null) {
      return null;
    }
    final parts = <String>[];
    if (status != AppUpdateStatus.updateAvailable) {
      final version = release.version?.toString() ?? release.tagName;
      parts.add('${l10n.appUpdateLatestVersion} $version');
    }
    if (release.publishedAt != null) {
      parts.add(_formatDate(release.publishedAt!));
    }
    if (asset != null) {
      parts.add(_formatBytes(asset.size));
    }
    return parts.isEmpty ? null : parts.join(' · ');
  }

  String _statusText(
    AppLocalizations l10n,
    AppUpdateController controller,
  ) {
    return switch (controller.status) {
      AppUpdateStatus.checking => l10n.appUpdateChecking,
      AppUpdateStatus.upToDate => l10n.appUpdateUpToDate,
      AppUpdateStatus.updateAvailable => l10n.appUpdateAvailable(
          controller.release?.version?.toString() ??
              controller.release?.tagName ??
              '',
        ),
      AppUpdateStatus.downloading => l10n.appUpdateDownloading(
          ((controller.downloadProgress ?? 0) * 100).round(),
        ),
      AppUpdateStatus.ready => l10n.appUpdateReady,
      AppUpdateStatus.installerHandoff => l10n.appUpdateInstallerOpened,
      AppUpdateStatus.error => _errorText(l10n, controller.errorKind),
      AppUpdateStatus.idle => l10n.settingsUpdateSubtitleIdle,
    };
  }

  String _errorText(AppLocalizations l10n, AppUpdateErrorKind? kind) {
    return switch (kind) {
      AppUpdateErrorKind.rateLimited => l10n.appUpdateRateLimited,
      AppUpdateErrorKind.network => l10n.appUpdateNetworkError,
      AppUpdateErrorKind.noCompatibleRelease => l10n.appUpdateNoRelease,
      AppUpdateErrorKind.missingDigest => l10n.appUpdateNoDigest,
      AppUpdateErrorKind.digestMismatch => l10n.appUpdateDigestMismatch,
      AppUpdateErrorKind.downloadFailed => l10n.appUpdateDownloadFailed,
      AppUpdateErrorKind.installPermissionDenied =>
        l10n.appUpdatePermissionDenied,
      AppUpdateErrorKind.installFailed => l10n.appUpdateInstallFailed,
      AppUpdateErrorKind.unsupportedPlatform => l10n.appUpdateUnsupported,
      AppUpdateErrorKind.wifiRequired => l10n.appUpdateWifiRequired,
      AppUpdateErrorKind.notFound ||
      AppUpdateErrorKind.malformedResponse ||
      null =>
        l10n.appUpdateNetworkError,
    };
  }

  IconData _statusIcon(AppUpdateStatus status) {
    return switch (status) {
      AppUpdateStatus.checking => Icons.sync_rounded,
      AppUpdateStatus.upToDate => Icons.check_circle_outline_rounded,
      AppUpdateStatus.updateAvailable => Icons.system_update_rounded,
      AppUpdateStatus.downloading => Icons.downloading_rounded,
      AppUpdateStatus.ready => Icons.install_mobile_rounded,
      AppUpdateStatus.installerHandoff => Icons.open_in_new_rounded,
      AppUpdateStatus.error => Icons.error_outline_rounded,
      AppUpdateStatus.idle => Icons.info_outline_rounded,
    };
  }

  Color _statusColor(ColorScheme scheme, AppUpdateStatus status) {
    if (status == AppUpdateStatus.error) {
      return scheme.error;
    }
    if (status == AppUpdateStatus.upToDate) {
      return AppDesignTokens.success;
    }
    return scheme.primary;
  }

  String _platformLabel(PlatformCapabilitiesSnapshot snapshot) {
    if (snapshot.isWeb) {
      return 'Web';
    }
    return switch (snapshot.targetPlatform) {
      TargetPlatform.android => 'Android',
      TargetPlatform.iOS => 'iOS',
      TargetPlatform.macOS => 'macOS',
      TargetPlatform.windows => 'Windows',
      TargetPlatform.linux => 'Linux',
      TargetPlatform.fuchsia => 'Fuchsia',
      // Flutter-OH adds TargetPlatform.ohos; official Flutter considers this
      // case unreachable.
      // ignore: unreachable_switch_case
      _ => snapshot.isOhos ? 'HarmonyOS' : 'Unknown',
    };
  }

  String _formatDate(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }

  String _formatDateTime(DateTime date) {
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return '${_formatDate(date)} $hour:$minute';
  }

  String _formatBytes(int bytes) {
    if (bytes >= 1000000) {
      return '${(bytes / 1000000).toStringAsFixed(1)} MB';
    }
    if (bytes >= 1000) {
      return '${(bytes / 1000).toStringAsFixed(1)} KB';
    }
    return '$bytes B';
  }

  String _sanitizeNotes(String body) {
    final withoutDetails = body.replaceAll(
      RegExp(r'<details[\s\S]*?</details>', caseSensitive: false),
      '',
    );
    final sectionIndex = withoutDetails.indexOf('### 本次更新');
    final notes = sectionIndex >= 0
        ? withoutDetails.substring(sectionIndex)
        : withoutDetails;
    return notes.trim();
  }
}
