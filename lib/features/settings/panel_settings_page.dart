import 'package:flutter/material.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/layout/adaptive_layout.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/utils/snackbar_utils.dart';
import 'package:onepanel_client/features/settings/settings_provider.dart';
import 'package:onepanel_client/shared/widgets/forms/app_form_dialog.dart';
import 'package:onepanel_client/shared/widgets/section_card.dart';
import 'package:provider/provider.dart';

class PanelSettingsPage extends StatelessWidget {
  const PanelSettingsPage({super.key});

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
}
