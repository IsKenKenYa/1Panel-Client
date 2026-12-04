import 'package:flutter/material.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/layout/adaptive_layout.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/features/settings/settings_provider.dart';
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
}
