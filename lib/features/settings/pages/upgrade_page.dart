import 'package:flutter/material.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';
import 'package:provider/provider.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/utils/snackbar_utils.dart';
import 'package:onepanel_client/features/settings/providers/settings_provider.dart';

class UpgradePage extends StatefulWidget {
  const UpgradePage({super.key});

  @override
  State<UpgradePage> createState() => _UpgradePageState();
}

class _UpgradePageState extends State<UpgradePage> {
  Future<dynamic>? _upgradeInfoFuture;
  Future<List<dynamic>?>? _releasesFuture;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  void _loadData() {
    final provider = context.read<SettingsProvider>();
    _upgradeInfoFuture = provider.loadUpgradeInfo();
    _releasesFuture = provider.getUpgradeReleases();
  }

  // Component-by-component comparison because string ordering fails for semver
  // (e.g. "1.9.0" > "1.10.0" lexicographically but is actually older).
  bool _isDowngrade(String currentVersion, String targetVersion) {
    final current = _parseVersion(currentVersion);
    final target = _parseVersion(targetVersion);
    if (current == null || target == null) return false;
    for (var i = 0; i < 3; i++) {
      if (target[i] < current[i]) return true;
      if (target[i] > current[i]) return false;
    }
    return false;
  }

  List<int>? _parseVersion(String version) {
    final match = RegExp(r'v?(\d+)\.(\d+)\.(\d+)').firstMatch(version);
    if (match == null) return null;
    return [
      int.parse(match.group(1)!),
      int.parse(match.group(2)!),
      int.parse(match.group(3)!),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final provider = context.watch<SettingsProvider>();
    final currentVersion = provider.data.systemSettings?.systemVersion ?? '-';

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(title: Text(l10n.upgradeTitle)),
      body: FutureBuilder(
        future: _upgradeInfoFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, size: 48, color: Colors.red),
                  const SizedBox(height: 16),
                  Text(l10n.commonLoadFailedTitle),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () {
                      setState(() {
                        _loadData();
                      });
                    },
                    child: Text(l10n.commonRetry),
                  ),
                ],
              ),
            );
          }

          return ListView(
            padding: AppDesignTokens.scrollPagePadding(context),
            children: [
              SectionPropertyList(
                title: l10n.upgradeCurrentVersion,
                properties: [
                  SectionProperty(
                    label: l10n.upgradeCurrentVersionLabel,
                    value: currentVersion,
                  ),
                ],
              ),
              const SizedBox(height: AppDesignTokens.spacingLg),
              SectionCard(
                title: l10n.upgradeAvailableVersions,
                padding: EdgeInsets.zero,
                child: FutureBuilder<List<dynamic>?>(
                  future: _releasesFuture,
                  builder: (context, releasesSnapshot) {
                    if (releasesSnapshot.connectionState ==
                        ConnectionState.waiting) {
                      return const Padding(
                        padding: AppDesignTokens.cardPadding,
                        child: Center(child: CircularProgressIndicator()),
                      );
                    }

                    if (releasesSnapshot.hasError) {
                      return Padding(
                        padding: AppDesignTokens.cardPadding,
                        child: Center(
                          child: Column(
                            children: [
                              const Icon(
                                Icons.error_outline,
                                color: Colors.red,
                                size: 48,
                              ),
                              const SizedBox(height: 8),
                              Text(l10n.commonLoadFailedTitle),
                            ],
                          ),
                        ),
                      );
                    }

                    final releases = releasesSnapshot.data;
                    if (releases == null || releases.isEmpty) {
                      return Padding(
                        padding: AppDesignTokens.cardPadding,
                        child: Center(
                          child: Column(
                            children: [
                              const Icon(
                                Icons.check_circle,
                                color: Colors.green,
                                size: 48,
                              ),
                              const SizedBox(height: 8),
                              Text(l10n.upgradeNoUpdates),
                            ],
                          ),
                        ),
                      );
                    }

                    return Column(
                      children: [
                        for (final (index, release)
                            in releases.indexed) ...[
                          Builder(
                            builder: (context) {
                              final version = release['version'] as String? ??
                                  'Unknown';
                              final description =
                                  release['description'] as String? ?? '';
                              final isLatest = release['isLatest'] == true;
                              final isDowngrade = _isDowngrade(
                                currentVersion,
                                version,
                              );
                              return ListTile(
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: AppDesignTokens.spacingLg,
                                  vertical: AppDesignTokens.spacingXs,
                                ),
                                leading: Icon(
                                  isLatest
                                      ? Icons.new_releases_outlined
                                      : isDowngrade
                                          ? Icons.history
                                          : Icons.update_outlined,
                                  color: isLatest
                                      ? AppDesignTokens.success
                                      : isDowngrade
                                          ? AppDesignTokens.warning
                                          : null,
                                ),
                                title: Row(
                                  children: [
                                    Flexible(child: Text(version)),
                                    if (isLatest) ...[
                                      const SizedBox(
                                        width: AppDesignTokens.spacingSm,
                                      ),
                                      StatusLabelWidget(
                                        label: l10n.upgradeLatest,
                                        color: AppDesignTokens.success,
                                      ),
                                    ],
                                    if (isDowngrade) ...[
                                      const SizedBox(
                                        width: AppDesignTokens.spacingSm,
                                      ),
                                      StatusLabelWidget(
                                        label: l10n.upgradeDowngradeButton,
                                        color: AppDesignTokens.warning,
                                      ),
                                    ],
                                  ],
                                ),
                                subtitle: description.isNotEmpty
                                    ? Text(
                                        description,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      )
                                    : null,
                                trailing: IconButton(
                                  icon: const Icon(Icons.notes_outlined),
                                  tooltip: l10n.upgradeViewNotes,
                                  onPressed: () => _showReleaseNotes(
                                    context,
                                    provider,
                                    l10n,
                                    version,
                                  ),
                                ),
                                onTap: () => _showUpgradeDialog(
                                  context,
                                  provider,
                                  l10n,
                                  version,
                                  isDowngrade,
                                ),
                              );
                            },
                          ),
                          if (index < releases.length - 1)
                            Divider(
                              height: 1,
                              thickness: 1,
                              indent: AppDesignTokens.spacingLg,
                              endIndent: AppDesignTokens.spacingLg,
                              color: Theme.of(context)
                                  .colorScheme
                                  .outlineVariant
                                  .withValues(alpha: 0.5),
                            ),
                        ],
                      ],
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showReleaseNotes(
    BuildContext context,
    SettingsProvider provider,
    AppLocalizations l10n,
    String version,
  ) {
    final notesFuture = provider.getReleaseNotes(version);
    showAppFormSheet<void>(
      context,
      title: l10n.upgradeNotesTitle(version),
      showCloseButton: false,
      builder: (sheetContext) => ListView(
        shrinkWrap: true,
        padding: AppDesignTokens.cardPadding,
        children: [
          FutureBuilder<String?>(
            future: notesFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return SizedBox(
                  height: 100,
                  child: Center(child: Text(l10n.upgradeNotesLoading)),
                );
              }

              if (snapshot.hasError || snapshot.data == null) {
                return Text(l10n.upgradeNotesError);
              }

              final notes = snapshot.data!;
              return Text(notes.isEmpty ? l10n.upgradeNotesEmpty : notes);
            },
          ),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton(
              onPressed: () => Navigator.of(sheetContext).pop(),
              child: Text(l10n.commonConfirm),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showUpgradeDialog(
    BuildContext context,
    SettingsProvider provider,
    AppLocalizations l10n,
    String version,
    bool isDowngrade,
  ) async {
    final confirmed = await ConfirmActionSheetWidget.show(
      context,
      title: isDowngrade ? l10n.upgradeDowngradeConfirm : l10n.upgradeConfirm,
      message: isDowngrade
          ? l10n.upgradeDowngradeMessage(version)
          : l10n.upgradeConfirmMessage(version),
      confirmLabel: isDowngrade
          ? l10n.upgradeDowngradeButton
          : l10n.upgradeButton,
      isDestructive: isDowngrade,
    );
    if (!confirmed || !context.mounted) return;
    final success = await provider.upgrade(version: version);
    if (!context.mounted) return;
    if (success) {
      SnackBarUtils.showSuccess(context, l10n.upgradeStarted);
    } else {
      SnackBarUtils.showError(context, l10n.commonSaveFailed);
    }
  }
}
