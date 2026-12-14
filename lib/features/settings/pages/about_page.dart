import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:onepanel_client/config/app_route_constants.dart';
import 'package:onepanel_client/core/config/build_metadata_config.dart';
import 'package:onepanel_client/core/config/release_channel_config.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/platform/platform_capabilities.dart';
import 'package:onepanel_client/core/services/app_update/app_update_controller.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/utils/snackbar_utils.dart';
import 'package:onepanel_client/data/models/app_update_models.dart';
import 'package:onepanel_client/shared/widgets/settings_scaffold.dart';
import 'package:onepanel_client/shared/shell/shell_navigation.dart';
import 'package:onepanel_client/shared/widgets/section_card.dart';
import 'package:provider/provider.dart';

class AboutPage extends StatefulWidget {
  const AboutPage({super.key});

  static const officialDomainName = 'onepanel.iskenkenya.com';
  static const officialDomainUrl = 'https://$officialDomainName';
  static const repoSsh = 'git@github.com:IsKenKenYa/1Panel-Client.git';
  static const repoHttps = 'https://github.com/IsKenKenYa/1Panel-Client.git';
  static const issuesUrl = 'https://github.com/IsKenKenYa/1Panel-Client/issues';
  static const releasesUrl =
      'https://github.com/IsKenKenYa/1Panel-Client/releases';

  @override
  State<AboutPage> createState() => _AboutPageState();
}

class _AboutPageState extends State<AboutPage> {
  late final Future<PackageInfo> _packageInfoFuture;

  @override
  void initState() {
    super.initState();
    _packageInfoFuture = PackageInfo.fromPlatform();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final channelLabel = _channelLabel(context);
    final update = context.watch<AppUpdateController?>();
    final platformLabel = _platformLabel();
    return SettingsScaffold(
      title: l10n.aboutPageTitle,
      body: FutureBuilder<PackageInfo>(
        future: _packageInfoFuture,
        builder: (context, snapshot) {
          final packageInfo = snapshot.data;
          return ListView(
            padding: AppDesignTokens.scrollPagePadding(context),
            children: [
              _HeroCard(packageInfo: packageInfo),
              const SizedBox(height: AppDesignTokens.spacingLg),
              SectionCard(
                title: l10n.aboutBuildSectionTitle,
                padding: AppDesignTokens.cardPadding,
                child: Column(
                  children: [
                    _InfoRow(
                      label: l10n.aboutVersionLabel,
                      value: packageInfo?.version ?? '-',
                    ),
                    const Divider(height: 24),
                    _InfoRow(
                      label: l10n.aboutBuildLabel,
                      value: packageInfo?.buildNumber ?? '-',
                    ),
                    const Divider(height: 24),
                    _InfoRow(
                      label: l10n.aboutPackageNameLabel,
                      value: packageInfo?.packageName ?? '-',
                    ),
                    const Divider(height: 24),
                    _InfoRow(
                      label: l10n.aboutChannelLabel,
                      value: channelLabel,
                    ),
                    const Divider(height: 24),
                    _InfoRow(
                      label: l10n.aboutPlatformLabel,
                      value: platformLabel,
                    ),
                    if (update?.deviceAbi != null) ...[
                      const Divider(height: 24),
                      _InfoRow(
                        label: l10n.aboutAbiLabel,
                        value: update!.deviceAbi!,
                      ),
                    ],
                    const Divider(height: 24),
                    _InfoRow(
                      label: l10n.aboutBranchLabel,
                      value: AppReleaseChannelConfig.branchName.isEmpty
                          ? l10n.aboutBuildLocalValue
                          : AppReleaseChannelConfig.branchName,
                      onCopy: AppReleaseChannelConfig.branchName.isEmpty
                          ? null
                          : () => _copyText(
                                context,
                                AppReleaseChannelConfig.branchName,
                              ),
                    ),
                    const Divider(height: 24),
                    _InfoRow(
                      label: l10n.aboutCommitLabel,
                      value: BuildMetadataConfig.shortCommit.isEmpty
                          ? l10n.aboutBuildLocalValue
                          : BuildMetadataConfig.shortCommit,
                      onCopy: BuildMetadataConfig.gitCommit.isEmpty
                          ? null
                          : () => _copyText(
                                context,
                                BuildMetadataConfig.gitCommit,
                              ),
                    ),
                    const Divider(height: 24),
                    _InfoRow(
                      label: l10n.aboutBuildDateLabel,
                      value: BuildMetadataConfig.buildDate.isEmpty
                          ? l10n.aboutBuildLocalValue
                          : BuildMetadataConfig.buildDate,
                      onCopy: BuildMetadataConfig.buildDate.isEmpty
                          ? null
                          : () => _copyText(
                                context,
                                BuildMetadataConfig.buildDate,
                              ),
                    ),
                    const Divider(height: 24),
                    _InfoRow(
                      label: l10n.aboutOfficialDomainLabel,
                      value: AboutPage.officialDomainName,
                      onOpen: () =>
                          _openLink(context, AboutPage.officialDomainUrl),
                      onCopy: () =>
                          _copyText(context, AboutPage.officialDomainName),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppDesignTokens.spacingLg),
              if (update != null) ...[
                SectionCard(
                  title: l10n.aboutUpdateSectionTitle,
                  padding: AppDesignTokens.cardPadding,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_updateSummary(l10n, update)),
                      if (update.release != null) ...[
                        const SizedBox(height: AppDesignTokens.spacingSm),
                        _InfoRow(
                          label: l10n.appUpdateLatestVersion,
                          value: update.release!.version?.toString() ??
                              update.release!.tagName,
                        ),
                      ],
                      const SizedBox(height: AppDesignTokens.spacingMd),
                      Wrap(
                        spacing: AppDesignTokens.spacingSm,
                        runSpacing: AppDesignTokens.spacingSm,
                        children: [
                          FilledButton.icon(
                            onPressed: update.status ==
                                    AppUpdateStatus.checking
                                ? null
                                : () => _checkForUpdate(context),
                            icon: const Icon(Icons.system_update_outlined),
                            label: Text(l10n.aboutUpdateCheckAction),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => openRouteRespectingShell(
                              context,
                              AppRoutes.settingsUpdate,
                            ),
                            icon: const Icon(Icons.arrow_forward_rounded),
                            label: Text(l10n.aboutUpdateDetailsAction),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppDesignTokens.spacingLg),
              ],
              SectionCard(
                title: l10n.aboutProjectSectionTitle,
                padding: AppDesignTokens.cardPadding,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.aboutProjectSummary),
                    const SizedBox(height: AppDesignTokens.spacingSm),
                    Text(l10n.aboutProjectFeatureList),
                    const SizedBox(height: AppDesignTokens.spacingMd),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        FilledButton.icon(
                          onPressed: () =>
                              _openLink(context, AboutPage.issuesUrl),
                          icon: const Icon(Icons.feedback_outlined),
                          label: Text(l10n.aboutFeedbackAction),
                        ),
                        OutlinedButton.icon(
                          onPressed: () =>
                              _openLink(context, AboutPage.releasesUrl),
                          icon: const Icon(Icons.open_in_new),
                          label: Text(l10n.aboutReleaseAction),
                        ),
                      ],
                    )
                  ],
                ),
              ),
              const SizedBox(height: AppDesignTokens.spacingLg),
              SectionCard(
                title: l10n.aboutRepositorySectionTitle,
                padding: AppDesignTokens.cardPadding,
                child: Column(
                  children: [
                    _LinkRow(
                      label: l10n.aboutRepositoryHttpsLabel,
                      value: AboutPage.repoHttps,
                      onOpen: () => _openLink(context, AboutPage.repoHttps),
                    ),
                    const Divider(height: 24),
                    _LinkRow(
                      label: l10n.aboutRepositorySshLabel,
                      value: AboutPage.repoSsh,
                      onCopy: () => _copyText(context, AboutPage.repoSsh),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  String _updateSummary(
    AppLocalizations l10n,
    AppUpdateController controller,
  ) {
    return switch (controller.status) {
      AppUpdateStatus.checking => l10n.aboutUpdateChecking,
      AppUpdateStatus.upToDate => l10n.aboutUpdateLatest,
      AppUpdateStatus.updateAvailable => l10n.aboutUpdateAvailable(
          controller.release?.version?.toString() ??
              controller.release?.tagName ??
              '',
        ),
      AppUpdateStatus.error => l10n.aboutUpdateError,
      AppUpdateStatus.downloading ||
      AppUpdateStatus.ready ||
      AppUpdateStatus.installerHandoff =>
        l10n.aboutUpdateAvailable(
          controller.release?.version?.toString() ??
              controller.release?.tagName ??
              '',
        ),
      AppUpdateStatus.idle => l10n.settingsUpdateSubtitleIdle,
    };
  }

  Future<void> _checkForUpdate(BuildContext context) async {
    final controller = context.read<AppUpdateController>();
    final l10n = context.l10n;
    await controller.check();
    if (!context.mounted || controller.errorKind == null) {
      return;
    }
    SnackBarUtils.showError(context, l10n.aboutUpdateError);
  }

  String _platformLabel() {
    final snapshot = PlatformCapabilities.current();
    return snapshot.isWeb ? 'Web' : snapshot.targetPlatform.name;
  }

  Future<void> _openLink(BuildContext context, String url) async {
    final ok = await launchUrl(
      Uri.parse(url),
      mode: LaunchMode.externalApplication,
    );
    if (!ok && context.mounted) {
      SnackBarUtils.showError(context, context.l10n.aboutLinkOpenFailed);
    }
  }

  Future<void> _copyText(BuildContext context, String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!context.mounted) return;
    SnackBarUtils.showSuccess(context, context.l10n.commonCopied);
  }

  String _channelLabel(BuildContext context) {
    final l10n = context.l10n;
    switch (AppReleaseChannelConfig.current) {
      case AppReleaseChannel.preview:
        return l10n.releaseChannelPreview;
      case AppReleaseChannel.alpha:
        return l10n.releaseChannelAlpha;
      case AppReleaseChannel.beta:
        return l10n.releaseChannelBeta;
      case AppReleaseChannel.preRelease:
        return l10n.releaseChannelPreRelease;
      case AppReleaseChannel.release:
        return l10n.releaseChannelRelease;
    }
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.packageInfo});

  final PackageInfo? packageInfo;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Image.asset(
                'assets/branding/app_icon_preview.png',
                width: 80,
                height: 80,
              ),
            ),
            const SizedBox(height: AppDesignTokens.spacingMd),
            Text(
              context.l10n.appName,
              style: Theme.of(context).textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
            if (packageInfo != null) ...[
              const SizedBox(height: AppDesignTokens.spacingSm),
              Text(
                '${packageInfo!.version} (${packageInfo!.buildNumber})',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
              ),
            ],
            const SizedBox(height: AppDesignTokens.spacingSm),
            Text(
              AboutPage.officialDomainName,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: colorScheme.primary,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.label,
    required this.value,
    this.onCopy,
    this.onOpen,
  });

  final String label;
  final String value;
  final VoidCallback? onCopy;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    return Row(
      children: [
        Text(
          label,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleSmall,
          ),
        ),
        if (onOpen != null)
          IconButton(
            tooltip: l10n.aboutLinkOpenAction,
            icon: const Icon(Icons.open_in_new, size: 18),
            onPressed: onOpen,
          ),
        if (onCopy != null)
          IconButton(
            tooltip: l10n.commonCopy,
            icon: const Icon(Icons.copy_outlined, size: 18),
            onPressed: onCopy,
          ),
      ],
    );
  }
}

class _LinkRow extends StatelessWidget {
  const _LinkRow({
    required this.label,
    required this.value,
    this.onOpen,
    this.onCopy,
  });

  final String label;
  final String value;
  final VoidCallback? onOpen;
  final VoidCallback? onCopy;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: AppDesignTokens.spacingXs),
        // 只读可选中文本没有可见标签，读屏名称取文本正文本身。
        Semantics(
          label: value,
          excludeSemantics: true,
          child: SelectableText(value),
        ),
        const SizedBox(height: AppDesignTokens.spacingSm),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (onOpen != null)
              OutlinedButton.icon(
                onPressed: onOpen,
                icon: const Icon(Icons.open_in_new),
                label: Text(
                  context.l10n.aboutRepositoryOpenAction,
                ),
              ),
            if (onCopy != null)
              OutlinedButton.icon(
                onPressed: onCopy,
                icon: const Icon(Icons.copy_outlined),
                label: Text(context.l10n.commonCopy),
              ),
          ],
        ),
      ],
    );
  }
}
