import 'package:flutter/material.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/layout/adaptive_layout.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/utils/snackbar_utils.dart';
import 'package:onepanel_client/features/settings/providers/settings_provider.dart';
import 'package:onepanel_client/shared/widgets/forms/app_form_dialog.dart';
import 'package:onepanel_client/shared/widgets/section_card.dart';
import 'package:provider/provider.dart';

class PanelSettingsPage extends StatefulWidget {
  const PanelSettingsPage({super.key});

  @override
  State<PanelSettingsPage> createState() => _PanelSettingsPageState();
}

class _PanelSettingsPageState extends State<PanelSettingsPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<SettingsProvider>().loadFileHistorySetting();
      context.read<SettingsProvider>().loadFilesAiSetting();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final provider = context.watch<SettingsProvider>();
    final settings = provider.data.systemSettings;
    final spec = AdaptiveLayoutSpec.of(context);

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(title: Text(l10n.panelSettingsTitle)),
      body: AdaptiveWidthContainer(
        maxWidth: spec.contentMaxWidth,
        child: ListView(
          padding: AppDesignTokens.scrollPagePadding(context),
          children: [
            SectionPropertyList(
              title: l10n.panelSettingsBasicInfo,
              properties: [
                SectionProperty(
                  label: l10n.panelSettingsPanelName,
                  value: settings?.panelName ?? '-',
                ),
                SectionProperty(
                  label: l10n.panelSettingsVersion,
                  value: settings?.systemVersion ?? '-',
                ),
                SectionProperty(
                  label: l10n.panelSettingsPort,
                  value: settings?.serverPort ?? '-',
                ),
                SectionProperty(
                  label: l10n.panelSettingsBindAddress,
                  value: settings?.bindAddress ?? '-',
                ),
              ],
            ),
            const SizedBox(height: AppDesignTokens.spacingLg),
            SectionCard(
              title: l10n.panelSettingsAccessTitle,
              child: Column(
                children: [
                  ListTile(
                    title: Text(l10n.panelSettingsPort),
                    subtitle: Text(settings?.serverPort ?? '-'),
                    trailing: const Icon(Icons.edit_outlined),
                    onTap: () => _editPort(context, provider),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    title: Text(l10n.panelSettingsBindAddress),
                    subtitle: Text(settings?.bindAddress ?? '-'),
                    trailing: const Icon(Icons.edit_outlined),
                    onTap: () => _editBindAddress(context, provider),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppDesignTokens.spacingLg),
            SectionPropertyList(
              title: l10n.panelSettingsAdvanced,
              properties: [
                SectionProperty(
                  label: l10n.panelSettingsDeveloperMode,
                  value: _isEnabled(settings?.developerMode)
                      ? l10n.systemSettingsEnabled
                      : l10n.systemSettingsDisabled,
                ),
                SectionProperty(
                  label: l10n.panelSettingsIpv6,
                  value: _isEnabled(settings?.ipv6)
                      ? l10n.systemSettingsEnabled
                      : l10n.systemSettingsDisabled,
                ),
                SectionProperty(
                  label: l10n.panelSettingsSessionTimeout,
                  value: l10n
                      .panelSettingsMinutes(settings?.sessionTimeout ?? '30'),
                ),
              ],
            ),
            const SizedBox(height: AppDesignTokens.spacingLg),
            SectionCard(
              title: l10n.fileHistorySettingsTitle,
              child: Column(
                children: [
                  SwitchListTile(
                    title: Text(l10n.fileHistorySettingsEnable),
                    value: provider.fileHistoryEnabled,
                    onChanged: (enabled) =>
                        _toggleFileHistory(context, provider, enabled),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    title: Text(l10n.fileHistorySettingsMaxPerPath),
                    subtitle: Text(provider.fileHistoryMaxPerPath?.toString() ?? '-'),
                    trailing: const Icon(Icons.edit_outlined),
                    onTap: () => _editFileHistoryNumber(
                      context,
                      provider,
                      label: l10n.fileHistorySettingsMaxPerPathLabel,
                      initialValue: provider.fileHistoryMaxPerPath,
                      maxValue: 1000,
                      apply: (value) => provider.updateFileHistorySetting(
                        enable: provider.fileHistoryEnabled,
                        maxPerPath: value,
                        diskQuotaMB: provider.fileHistoryDiskQuotaMB,
                      ),
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    title: Text(l10n.fileHistorySettingsDiskQuota),
                    subtitle: Text(
                      provider.fileHistoryDiskQuotaMB?.toString() ?? '-',
                    ),
                    trailing: const Icon(Icons.edit_outlined),
                    onTap: () => _editFileHistoryNumber(
                      context,
                      provider,
                      label: l10n.fileHistorySettingsDiskQuotaLabel,
                      initialValue: provider.fileHistoryDiskQuotaMB,
                      maxValue: 1048576,
                      apply: (value) => provider.updateFileHistorySetting(
                        enable: provider.fileHistoryEnabled,
                        maxPerPath: provider.fileHistoryMaxPerPath,
                        diskQuotaMB: value,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppDesignTokens.spacingLg),
            SectionCard(
              title: l10n.filesAiSettingsTitle,
              padding: EdgeInsets.zero,
              child: SwitchListTile.adaptive(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: AppDesignTokens.spacingLg,
                ),
                secondary: const Icon(Icons.auto_awesome_outlined),
                title: Text(l10n.filesAiSettingsEnable),
                value: provider.filesAiEnabled,
                onChanged: (value) => _toggleFilesAi(context, provider, value),
              ),
            ),
            SectionEntryList(
              items: [
                SectionEntryItem(
                  icon: Icons.account_circle_outlined,
                  title: l10n.filesAiSettingsAccount,
                  subtitle: provider.filesAiAccountId ?? '-',
                  onTap: () => _editFilesAiAccount(context, provider),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  bool _isEnabled(String? value) {
    if (value == null) return false;
    return value.toLowerCase() == 'enable' || value.toLowerCase() == 'true';
  }

  Future<void> _editPort(BuildContext context, SettingsProvider provider) async {
    final l10n = context.l10n;
    final value = await showAppTextInputDialog(
      context,
      title: l10n.panelSettingsPortEditTitle,
      labelText: l10n.panelSettingsPortField,
      initialValue: provider.data.systemSettings?.serverPort ?? '',
      keyboardType: TextInputType.number,
    );
    if (value == null || !context.mounted) return;
    final port = int.tryParse(value.trim());
    if (port == null || port < 1 || port > 65535) {
      SnackBarUtils.showError(context, l10n.panelSettingsPortInvalid);
      return;
    }
    final saved = await provider.updatePanelPort(port);
    if (!context.mounted) return;
    if (saved) {
      SnackBarUtils.showSuccess(context, l10n.commonSaveSuccess);
    }
  }

  Future<void> _editBindAddress(
    BuildContext context,
    SettingsProvider provider,
  ) async {
    final l10n = context.l10n;
    final value = await showAppTextInputDialog(
      context,
      title: l10n.panelSettingsBindEditTitle,
      labelText: l10n.panelSettingsBindField,
      hintText: l10n.panelSettingsBindHint,
      initialValue: provider.data.systemSettings?.bindAddress ?? '',
      allowEmpty: true,
    );
    if (value == null || !context.mounted) return;
    final saved = await provider.updateBindAddress(value.trim());
    if (!context.mounted) return;
    if (saved) {
      SnackBarUtils.showSuccess(context, l10n.commonSaveSuccess);
    }
  }

  Future<void> _toggleFileHistory(
    BuildContext context,
    SettingsProvider provider,
    bool enabled,
  ) async {
    final l10n = context.l10n;
    await provider.updateFileHistorySetting(
      enable: enabled,
      maxPerPath: provider.fileHistoryMaxPerPath,
      diskQuotaMB: provider.fileHistoryDiskQuotaMB,
    );
    if (!context.mounted) return;
    SnackBarUtils.showSuccess(context, l10n.commonSaveSuccess);
  }

  Future<void> _editFileHistoryNumber(
    BuildContext context,
    SettingsProvider provider, {
    required String label,
    required int? initialValue,
    required int maxValue,
    required Future<bool> Function(int value) apply,
  }) async {
    final l10n = context.l10n;
    final raw = await showAppTextInputDialog(
      context,
      title: label,
      labelText: label,
      initialValue: initialValue?.toString() ?? '',
      keyboardType: TextInputType.number,
    );
    if (raw == null || !context.mounted) return;
    final value = int.tryParse(raw.trim());
    if (value == null || value < 0 || value > maxValue) {
      SnackBarUtils.showError(context, l10n.fileHistorySettingsInvalidNumber);
      return;
    }
    final saved = await apply(value);
    if (!context.mounted) return;
    if (saved) {
      SnackBarUtils.showSuccess(context, l10n.commonSaveSuccess);
    }
  }

  Future<void> _toggleFilesAi(
    BuildContext context,
    SettingsProvider provider,
    bool enabled,
  ) async {
    final l10n = context.l10n;
    final success = await provider.updateFilesAiSetting(
      enable: enabled,
      accountId: provider.filesAiAccountId,
    );
    if (!context.mounted) return;
    if (success) {
      SnackBarUtils.showSuccess(context, l10n.commonSaveSuccess);
    } else {
      SnackBarUtils.showError(context, l10n.commonSaveFailed);
    }
  }

  Future<void> _editFilesAiAccount(
    BuildContext context,
    SettingsProvider provider,
  ) async {
    final l10n = context.l10n;
    final value = await showAppTextInputDialog(
      context,
      title: l10n.filesAiSettingsAccount,
      labelText: l10n.filesAiSettingsAccountField,
      initialValue: provider.filesAiAccountId ?? '',
      allowEmpty: true,
      keyboardType: TextInputType.number,
    );
    if (value == null || !context.mounted) return;
    final success = await provider.updateFilesAiSetting(
      enable: provider.filesAiEnabled,
      accountId: value.trim().isEmpty ? null : value.trim(),
    );
    if (!context.mounted) return;
    if (success) {
      SnackBarUtils.showSuccess(context, l10n.commonSaveSuccess);
    } else {
      SnackBarUtils.showError(context, l10n.commonSaveFailed);
    }
  }
}
